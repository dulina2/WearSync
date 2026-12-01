import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/devices/data/device_repository.dart';
import 'package:wearsync/features/devices/domain/device_models.dart';
import 'package:wearsync/features/devices/presentation/device_detail_screen.dart';
import 'package:wearsync/features/devices/presentation/device_pair_screen.dart';
import 'package:wearsync/features/devices/presentation/devices_controller.dart';
import 'package:wearsync/features/devices/presentation/devices_screen.dart';

class _FakeDeviceRepository implements DeviceRepository {
  _FakeDeviceRepository(this.devices);

  final List<WearableDevice> devices;

  @override
  Future<List<WearableDevice>> listDevices() async => List.of(devices);

  @override
  Future<WearableDevice> getDeviceDetail(String deviceId) async {
    return devices.firstWhere((d) => d.id == deviceId);
  }

  @override
  Future<WearableDevice> registerDevice(CreateDeviceInput input) async {
    final created = WearableDevice(
      id: 'dev-new',
      name: input.name,
      manufacturer: input.manufacturer,
      model: input.model,
      hardwareIdentifier: input.hardwareIdentifier,
      protocol: input.protocol,
      status: input.status,
      batteryLevel: input.batteryLevel,
      firmwareVersion: input.firmwareVersion,
    );
    devices.insert(0, created);
    return created;
  }

  @override
  Future<WearableDevice> disconnectDevice(String deviceId) async {
    final idx = devices.indexWhere((d) => d.id == deviceId);
    final updated = devices[idx].copyWith(status: WearableStatus.disconnected);
    devices[idx] = updated;
    return updated;
  }

  @override
  Future<WearableDevice> reconnectDevice(String deviceId) async {
    final idx = devices.indexWhere((d) => d.id == deviceId);
    final updated = devices[idx].copyWith(status: WearableStatus.connected);
    devices[idx] = updated;
    return updated;
  }

  @override
  Future<WearableDevice> syncDevice(
    String deviceId, {
    int recordsSynced = 0,
  }) async {
    final idx = devices.indexWhere((d) => d.id == deviceId);
    final updated = devices[idx].copyWith(
      status: WearableStatus.connected,
      lastSyncedAt: DateTime.utc(2026, 12, 1, 8, 30),
    );
    devices[idx] = updated;
    return updated;
  }

  @override
  Future<void> removeDevice(String deviceId) async {
    devices.removeWhere((d) => d.id == deviceId);
  }
}

void main() {
  group('Phase 11 Device Management UI', () {
    testWidgets('renders paired BLE and unsupported device notices cleanly',
        (tester) async {
      final repo = _FakeDeviceRepository([
        const WearableDevice(
          id: 'd1',
          name: 'Polar H10',
          manufacturer: 'Polar',
          model: 'H10',
          hardwareIdentifier: 'AA:BB:CC:11:22:33',
          protocol: WearableProtocol.ble,
          status: WearableStatus.connected,
          batteryLevel: 92,
        ),
        const WearableDevice(
          id: 'd2',
          name: 'Legacy Proprietary Watch',
          manufacturer: 'VendorX',
          model: 'VX-1',
          hardwareIdentifier: 'VX-001',
          protocol: WearableProtocol.sdk,
          status: WearableStatus.unsupported,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [deviceRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DevicesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Polar H10'), findsOneWidget);
      expect(find.text('92%'), findsOneWidget);
      expect(find.text('Legacy Proprietary Watch'), findsOneWidget);
      expect(find.text('Unsupported Hardware'), findsOneWidget);
      expect(find.text('View Compatibility Details'), findsOneWidget);
    });

    testWidgets('disconnects a connected wearable and updates button to Reconnect',
        (tester) async {
      final repo = _FakeDeviceRepository([
        const WearableDevice(
          id: 'd1',
          name: 'Polar H10',
          manufacturer: 'Polar',
          model: 'H10',
          hardwareIdentifier: 'AA:BB:CC:11:22:33',
          protocol: WearableProtocol.ble,
          status: WearableStatus.connected,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [deviceRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DevicesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Disconnect'));
      await tester.pumpAndSettle();

      expect(find.text('Reconnect'), findsOneWidget);
    });

    testWidgets('validates required registration fields on DevicePairScreen',
        (tester) async {
      final repo = _FakeDeviceRepository([]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [deviceRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DevicePairScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.dragUntilVisible(
        find.text('Save Device'),
        find.byType(ListView),
        const Offset(0, -300),
      );
      await tester.tap(find.text('Save Device'));
      await tester.pumpAndSettle();

      expect(find.text('Device name is required'), findsOneWidget);
      expect(find.text('Manufacturer is required'), findsOneWidget);
    });

    testWidgets('DeviceDetailScreen renders logs, history, and triggers Sync Now',
        (tester) async {
      final repo = _FakeDeviceRepository([
        WearableDevice(
          id: 'd1',
          name: 'Polar H10',
          manufacturer: 'Polar',
          model: 'H10',
          hardwareIdentifier: 'AA:BB:CC:11:22:33',
          protocol: WearableProtocol.ble,
          status: WearableStatus.connected,
          batteryLevel: 88,
          firmwareVersion: '3.2.0',
          syncLogs: [
            DeviceSyncLogEntry(
              id: 's1',
              status: 'SUCCESS',
              dataSource: 'BLE_GATT',
              recordsSynced: 24,
              startedAt: DateTime.utc(2026, 12, 1, 7, 15),
            ),
          ],
          connections: [
            DeviceConnectionEvent(
              id: 'c1',
              eventType: 'CONNECTED',
              occurredAt: DateTime.utc(2026, 12, 1, 7, 10),
            ),
          ],
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [deviceRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DeviceDetailScreen(deviceId: 'd1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Polar H10'), findsOneWidget);
      expect(find.text('3.2.0'), findsOneWidget);
      expect(find.text('24 records'), findsOneWidget);
      expect(find.text('CONNECTED'), findsOneWidget);

      await tester.tap(find.text('Sync Now'));
      await tester.pumpAndSettle();
      expect(find.text('Polar H10 synced.'), findsOneWidget);
    });
  });
}
