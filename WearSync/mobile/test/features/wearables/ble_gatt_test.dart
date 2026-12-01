import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/wearables/data/ble_gatt_parser.dart';
import 'package:wearsync/features/wearables/data/ble_gatt_provider.dart';
import 'package:wearsync/features/wearables/presentation/ble_scanner_screen.dart';

class _FakeBleGateway implements BleGattGateway {
  _FakeBleGateway({
    required this.status,
    this.scanned = const [],
    this.snapshot,
  });

  BleAdapterStatus status;
  final List<BleScannedDevice> scanned;
  final BleConnectedSnapshot? snapshot;

  @override
  Future<BleAdapterStatus> checkStatus() async => status;

  @override
  Future<BleConnectedSnapshot> connectAndReadSnapshot(String remoteId) async {
    return snapshot!;
  }

  @override
  Future<void> disconnect(String remoteId) async {}

  @override
  Future<BleAdapterStatus> requestPermissions() async {
    status = BleAdapterStatus.ready;
    return status;
  }

  @override
  Stream<List<BleScannedDevice>> scanForDevices({
    Duration timeout = const Duration(seconds: 10),
  }) async* {
    yield scanned;
  }

  @override
  Future<void> stopScan() async {}

  @override
  Stream<int> subscribeHeartRate(String remoteId) => const Stream.empty();
}

void main() {
  group('Phase 14 BLE GATT Parsers', () {
    test('parses 8-bit and 16-bit Heart Rate Measurement (0x2A37) packets', () {
      // Flags 0x00 => UINT8 BPM = 72
      expect(BleGattParser.parseHeartRateBpm([0x00, 72]), 72);
      // Flags 0x01 => UINT16 LE BPM = 165 (0xA5, 0x00)
      expect(BleGattParser.parseHeartRateBpm([0x01, 0xA5, 0x00]), 165);
      // Invalid truncated / out-of-range values
      expect(BleGattParser.parseHeartRateBpm([0x00]), isNull);
      expect(BleGattParser.parseHeartRateBpm([0x00, 10]), isNull);
    });

    test('parses Battery Level (0x2A19) and detects standard GATT services', () {
      expect(BleGattParser.parseBatteryLevel([84]), 84);
      expect(BleGattParser.parseBatteryLevel([150]), isNull);
      expect(
        BleGattUuids.hasSupportedHealthService([
          '0000180d-0000-1000-8000-00805f9b34fb',
        ]),
        isTrue,
      );
      expect(
        BleGattUuids.hasSupportedHealthService(['fee0']),
        isFalse,
      );
    });
  });

  group('Phase 14 BleScannerScreen UI', () {
    testWidgets('shows permission prompt when BLE scan permission is missing',
        (tester) async {
      final gateway = _FakeBleGateway(status: BleAdapterStatus.permissionDenied);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [bleGattGatewayProvider.overrideWithValue(gateway)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const BleScannerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bluetooth Permission Required'), findsOneWidget);
      expect(find.text('Grant Bluetooth Permissions'), findsOneWidget);
    });

    testWidgets('scans peripherals and honestly flags unsupported proprietary watches',
        (tester) async {
      final gateway = _FakeBleGateway(
        status: BleAdapterStatus.ready,
        scanned: const [
          BleScannedDevice(
            remoteId: 'AA:BB:CC:DD:EE:01',
            name: 'Proprietary Band X',
            rssi: -62,
            advertisedServices: ['fee0'],
          ),
        ],
        snapshot: const BleConnectedSnapshot(
          remoteId: 'AA:BB:CC:DD:EE:01',
          name: 'Proprietary Band X',
          isSupportedGatt: false,
          unsupportedReason:
              'Device does not expose standard GATT Heart Rate (0x180D) or Battery (0x180F) services.',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [bleGattGatewayProvider.overrideWithValue(gateway)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const BleScannerScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Scan Nearby Wearables'));
      await tester.pumpAndSettle();

      expect(find.text('Proprietary Band X'), findsOneWidget);
      await tester.tap(find.text('Inspect'));
      await tester.pumpAndSettle();

      expect(find.text('Unsupported Proprietary Peripheral'), findsOneWidget);
      expect(find.text('Save as Unsupported Device'), findsOneWidget);
    });
  });
}
