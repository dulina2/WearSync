import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/wearable_data_provider.dart';
import 'ble_gatt_parser.dart';

enum BleAdapterStatus {
  ready,
  bluetoothOff,
  permissionDenied,
  permanentlyDenied,
  unsupportedHardware,
}

class BleScannedDevice {
  const BleScannedDevice({
    required this.remoteId,
    required this.name,
    required this.rssi,
    required this.advertisedServices,
  });

  final String remoteId;
  final String name;
  final int rssi;
  final List<String> advertisedServices;

  bool get hasSupportedGattHint =>
      BleGattUuids.hasSupportedHealthService(advertisedServices);
}

class BleHeartRateReading {
  const BleHeartRateReading({
    required this.bpm,
    required this.measuredAt,
  });

  final int bpm;
  final DateTime measuredAt;
}

class BleConnectedSnapshot {
  const BleConnectedSnapshot({
    required this.remoteId,
    required this.name,
    required this.isSupportedGatt,
    this.batteryLevel,
    this.manufacturer,
    this.model,
    this.firmwareVersion,
    this.discoveredServiceUuids = const [],
    this.heartRateReadings = const [],
    this.unsupportedReason,
  });

  final String remoteId;
  final String name;
  final bool isSupportedGatt;
  final int? batteryLevel;
  final String? manufacturer;
  final String? model;
  final String? firmwareVersion;
  final List<String> discoveredServiceUuids;
  final List<BleHeartRateReading> heartRateReadings;
  final String? unsupportedReason;
}

abstract interface class BleGattGateway {
  Future<BleAdapterStatus> checkStatus();

  Future<BleAdapterStatus> requestPermissions();

  Stream<List<BleScannedDevice>> scanForDevices({
    Duration timeout = const Duration(seconds: 10),
  });

  Future<void> stopScan();

  Future<BleConnectedSnapshot> connectAndReadSnapshot(String remoteId);

  Stream<int> subscribeHeartRate(String remoteId);

  Future<void> disconnect(String remoteId);
}

/// Real BLE GATT adapter backed by `flutter_blue_plus` and `permission_handler`.
class FlutterBluePlusGateway implements BleGattGateway {
  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<BleAdapterStatus> checkStatus() async {
    if (!_isMobilePlatform) {
      return BleAdapterStatus.unsupportedHardware;
    }

    try {
      final supported = await FlutterBluePlus.isSupported;
      if (!supported) {
        return BleAdapterStatus.unsupportedHardware;
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final scanStatus = await Permission.bluetoothScan.status;
        final connectStatus = await Permission.bluetoothConnect.status;
        if (scanStatus.isPermanentlyDenied ||
            connectStatus.isPermanentlyDenied) {
          return BleAdapterStatus.permanentlyDenied;
        }
        if (!scanStatus.isGranted || !connectStatus.isGranted) {
          return BleAdapterStatus.permissionDenied;
        }
      }

      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        return BleAdapterStatus.bluetoothOff;
      }
      return BleAdapterStatus.ready;
    } catch (_) {
      return BleAdapterStatus.unsupportedHardware;
    }
  }

  @override
  Future<BleAdapterStatus> requestPermissions() async {
    if (!_isMobilePlatform) {
      return BleAdapterStatus.unsupportedHardware;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();

      final scan = statuses[Permission.bluetoothScan];
      final connect = statuses[Permission.bluetoothConnect];
      if ((scan?.isPermanentlyDenied ?? false) ||
          (connect?.isPermanentlyDenied ?? false)) {
        return BleAdapterStatus.permanentlyDenied;
      }
      if (!(scan?.isGranted ?? false) || !(connect?.isGranted ?? false)) {
        return BleAdapterStatus.permissionDenied;
      }
    }

    return checkStatus();
  }

  @override
  Stream<List<BleScannedDevice>> scanForDevices({
    Duration timeout = const Duration(seconds: 10),
  }) async* {
    await FlutterBluePlus.startScan(timeout: timeout);

    await for (final results in FlutterBluePlus.scanResults) {
      final list = results
          .where((r) => r.device.platformName.isNotEmpty || r.advertisementData.advName.isNotEmpty)
          .map(
            (r) => BleScannedDevice(
              remoteId: r.device.remoteId.str,
              name: r.advertisementData.advName.isNotEmpty
                  ? r.advertisementData.advName
                  : r.device.platformName,
              rssi: r.rssi,
              advertisedServices: r.advertisementData.serviceUuids
                  .map((u) => u.str)
                  .toList(),
            ),
          )
          .toList()
        ..sort((a, b) => b.rssi.compareTo(a.rssi));

      yield list;
    }
  }

  @override
  Future<void> stopScan() async {
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
  }

  @override
  Future<BleConnectedSnapshot> connectAndReadSnapshot(String remoteId) async {
    final device = BluetoothDevice.fromId(remoteId);
    await device.connect(timeout: const Duration(seconds: 12));

    try {
      final services = await device.discoverServices();
      final serviceUuids = services.map((s) => s.serviceUuid.str).toList();
      final isSupported = BleGattUuids.hasSupportedHealthService(serviceUuids);

      int? batteryLevel;
      String? manufacturer;
      String? model;
      String? firmware;
      final hrReadings = <BleHeartRateReading>[];

      for (final service in services) {
        final sUuid = BleGattUuids.shortUuid(service.serviceUuid.str);

        if (sUuid == BleGattUuids.batteryService) {
          for (final c in service.characteristics) {
            if (BleGattUuids.shortUuid(c.characteristicUuid.str) ==
                    BleGattUuids.batteryLevelChar &&
                c.properties.read) {
              batteryLevel = BleGattParser.parseBatteryLevel(await c.read());
            }
          }
        } else if (sUuid == BleGattUuids.deviceInfoService) {
          for (final c in service.characteristics) {
            final cUuid = BleGattUuids.shortUuid(c.characteristicUuid.str);
            if (!c.properties.read) continue;
            if (cUuid == BleGattUuids.manufacturerNameChar) {
              manufacturer = BleGattParser.parseUtf8InfoString(await c.read());
            } else if (cUuid == BleGattUuids.modelNumberChar) {
              model = BleGattParser.parseUtf8InfoString(await c.read());
            } else if (cUuid == BleGattUuids.firmwareRevisionChar) {
              firmware = BleGattParser.parseUtf8InfoString(await c.read());
            }
          }
        } else if (sUuid == BleGattUuids.heartRateService) {
          for (final c in service.characteristics) {
            if (BleGattUuids.shortUuid(c.characteristicUuid.str) ==
                BleGattUuids.heartRateMeasurementChar) {
              if (c.properties.notify) {
                try {
                  await c.setNotifyValue(true);
                  final bytes = await c.onValueReceived.first.timeout(
                    const Duration(seconds: 4),
                  );
                  final bpm = BleGattParser.parseHeartRateBpm(bytes);
                  if (bpm != null) {
                    hrReadings.add(
                      BleHeartRateReading(
                        bpm: bpm,
                        measuredAt: DateTime.now().toUtc(),
                      ),
                    );
                  }
                } catch (_) {
                  // Device notified too slowly or no pulse detected yet; keep supported=true without inventing data.
                } finally {
                  try {
                    await c.setNotifyValue(false);
                  } catch (_) {}
                }
              } else if (c.properties.read) {
                final bpm = BleGattParser.parseHeartRateBpm(await c.read());
                if (bpm != null) {
                  hrReadings.add(
                    BleHeartRateReading(
                      bpm: bpm,
                      measuredAt: DateTime.now().toUtc(),
                    ),
                  );
                }
              }
            }
          }
        }
      }

      return BleConnectedSnapshot(
        remoteId: remoteId,
        name: device.platformName.isNotEmpty ? device.platformName : remoteId,
        isSupportedGatt: isSupported,
        batteryLevel: batteryLevel,
        manufacturer: manufacturer,
        model: model,
        firmwareVersion: firmware,
        discoveredServiceUuids: serviceUuids,
        heartRateReadings: hrReadings,
        unsupportedReason: isSupported
            ? null
            : 'Device does not expose standard GATT Heart Rate (0x180D) or Battery (0x180F) services.',
      );
    } finally {
      try {
        await device.disconnect();
      } catch (_) {}
    }
  }

  @override
  Stream<int> subscribeHeartRate(String remoteId) async* {
    final device = BluetoothDevice.fromId(remoteId);
    await device.connect(timeout: const Duration(seconds: 12));
    try {
      final services = await device.discoverServices();
      for (final service in services) {
        if (BleGattUuids.shortUuid(service.serviceUuid.str) ==
            BleGattUuids.heartRateService) {
          for (final c in service.characteristics) {
            if (BleGattUuids.shortUuid(c.characteristicUuid.str) ==
                BleGattUuids.heartRateMeasurementChar) {
              await c.setNotifyValue(true);
              await for (final bytes in c.onValueReceived) {
                final bpm = BleGattParser.parseHeartRateBpm(bytes);
                if (bpm != null) yield bpm;
              }
              return;
            }
          }
        }
      }
      throw const WearableFailure(
        'Heart Rate Measurement characteristic (0x2A37) not found on wearable.',
      );
    } finally {
      try {
        await device.disconnect();
      } catch (_) {}
    }
  }

  @override
  Future<void> disconnect(String remoteId) async {
    try {
      await BluetoothDevice.fromId(remoteId).disconnect();
    } catch (_) {}
  }
}

final bleGattGatewayProvider = Provider<BleGattGateway>((ref) {
  return FlutterBluePlusGateway();
});

final bleGattProviderInstance = Provider<BleGattWearableProvider>((ref) {
  return BleGattWearableProvider(gateway: ref.watch(bleGattGatewayProvider));
});

/// Phase 14 BLE GATT implementation of [WearableDataProvider].
class BleGattWearableProvider implements WearableDataProvider {
  BleGattWearableProvider({
    BleGattGateway? gateway,
  }) : _gateway = gateway ?? FlutterBluePlusGateway();

  final BleGattGateway _gateway;
  final Map<String, BleConnectedSnapshot> _recentSnapshots = {};

  void cacheSnapshot(BleConnectedSnapshot snapshot) {
    _recentSnapshots[snapshot.remoteId] = snapshot;
  }

  @override
  String get providerId => 'ble_gatt';

  @override
  String get displayName => 'Bluetooth Low Energy (GATT)';

  @override
  DataProvenance get provenance => DataProvenance.bleGatt;

  @override
  Set<WearableCapability> get supportedCapabilities => const {
        WearableCapability.heartRate,
        WearableCapability.battery,
      };

  @override
  Future<bool> isAvailable() async {
    final status = await _gateway.checkStatus();
    return status != BleAdapterStatus.unsupportedHardware;
  }

  @override
  Future<WearablePermissionStatus> checkPermissions() async {
    final status = await _gateway.checkStatus();
    return _mapPermission(status);
  }

  @override
  Future<WearablePermissionStatus> requestPermissions() async {
    final status = await _gateway.requestPermissions();
    return _mapPermission(status);
  }

  WearablePermissionStatus _mapPermission(BleAdapterStatus status) {
    return switch (status) {
      BleAdapterStatus.ready => const WearablePermissionStatus(
          granted: true,
          canRequest: false,
          rationale: 'Bluetooth Low Energy permissions and radio are ready.',
        ),
      BleAdapterStatus.bluetoothOff => const WearablePermissionStatus(
          granted: false,
          canRequest: false,
          needsSettings: true,
          rationale: 'Turn on Bluetooth in device settings to scan and sync wearables.',
        ),
      BleAdapterStatus.permissionDenied => const WearablePermissionStatus(
          granted: false,
          canRequest: true,
          rationale:
              'Bluetooth scan & connect permissions are required to discover compatible BLE GATT wearables.',
        ),
      BleAdapterStatus.permanentlyDenied => const WearablePermissionStatus(
          granted: false,
          canRequest: false,
          needsSettings: true,
          rationale:
              'Bluetooth permission was permanently denied. Enable Nearby Devices in Android/iOS Settings.',
        ),
      BleAdapterStatus.unsupportedHardware => const WearablePermissionStatus(
          granted: false,
          canRequest: false,
          rationale: 'Bluetooth Low Energy hardware is unavailable on this platform.',
        ),
    };
  }

  @override
  Future<WearableSyncBatch> readRecords(
    WearableSyncWindow window, {
    String? deviceId,
  }) async {
    if (deviceId == null || deviceId.isEmpty) {
      throw const WearableFailure(
        'Select or pair a BLE peripheral before reading GATT measurements.',
      );
    }

    final snapshot =
        _recentSnapshots[deviceId] ?? await _gateway.connectAndReadSnapshot(deviceId);

    if (!snapshot.isSupportedGatt) {
      throw WearableFailure(
        snapshot.unsupportedReason ??
            'Device does not expose standard GATT health characteristics.',
      );
    }

    return WearableSyncBatch(
      provenance: DataProvenance.bleGatt,
      deviceId: deviceId,
      heartRateRecords: snapshot.heartRateReadings
          .map(
            (r) => NormalizedHeartRateSample(
              externalRecordId:
                  'ble_${snapshot.remoteId}_hr_${r.measuredAt.millisecondsSinceEpoch}',
              bpm: r.bpm,
              measuredAt: r.measuredAt,
            ),
          )
          .toList(),
    );
  }
}
