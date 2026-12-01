import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../devices/domain/device_models.dart';
import '../../devices/presentation/devices_controller.dart';
import '../domain/wearable_data_provider.dart';
import 'ble_gatt_provider.dart';
import 'sync_orchestrator.dart';

/// Phase 14 BLE GATT Scanner, Peripheral Inspection, and Pairing Screen.
class BleScannerScreen extends ConsumerStatefulWidget {
  const BleScannerScreen({super.key});

  @override
  ConsumerState<BleScannerScreen> createState() => _BleScannerScreenState();
}

class _BleScannerScreenState extends ConsumerState<BleScannerScreen> {
  BleAdapterStatus? _adapterStatus;
  bool _checkingStatus = true;
  bool _isScanning = false;
  bool _isInspecting = false;
  bool _isSaving = false;
  String? _statusMessage;
  List<BleScannedDevice> _discovered = const [];
  BleConnectedSnapshot? _inspectedSnapshot;
  StreamSubscription<List<BleScannedDevice>>? _scanSubscription;

  @override
  void initState() {
    super.initState();
    _checkAdapter();
  }

  @override
  void dispose() {
    _scanSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkAdapter() async {
    setState(() => _checkingStatus = true);
    final status = await ref.read(bleGattGatewayProvider).checkStatus();
    if (!mounted) return;
    setState(() {
      _adapterStatus = status;
      _checkingStatus = false;
    });
  }

  Future<void> _requestPermissions() async {
    final status = await ref.read(bleGattGatewayProvider).requestPermissions();
    if (!mounted) return;
    setState(() => _adapterStatus = status);
    if (status == BleAdapterStatus.ready) {
      WearSyncFeedback.showSuccess(context, 'Bluetooth permissions granted.');
    }
  }

  Future<void> _startScan() async {
    await _scanSubscription?.cancel();
    setState(() {
      _isScanning = true;
      _statusMessage = null;
      _discovered = const [];
      _inspectedSnapshot = null;
    });

    final gateway = ref.read(bleGattGatewayProvider);
    _scanSubscription = gateway.scanForDevices().listen(
      (devices) {
        if (!mounted) return;
        setState(() => _discovered = devices);
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _isScanning = false;
          _statusMessage = 'BLE scan interrupted: $error';
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _isScanning = false);
      },
    );
  }

  Future<void> _stopScan() async {
    await _scanSubscription?.cancel();
    await ref.read(bleGattGatewayProvider).stopScan();
    if (!mounted) return;
    setState(() => _isScanning = false);
  }

  Future<void> _inspectDevice(BleScannedDevice device) async {
    await _stopScan();
    setState(() {
      _isInspecting = true;
      _inspectedSnapshot = null;
      _statusMessage = null;
    });

    try {
      final snapshot = await ref
          .read(bleGattGatewayProvider)
          .connectAndReadSnapshot(device.remoteId);
      if (!mounted) return;
      setState(() {
        _inspectedSnapshot = snapshot;
        _isInspecting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInspecting = false;
        _statusMessage = 'Unable to connect & read GATT services: $e';
      });
    }
  }

  Future<void> _saveInspectedDevice(BleConnectedSnapshot snapshot) async {
    setState(() => _isSaving = true);
    try {
      final registered = await ref
          .read(devicesControllerProvider.notifier)
          .registerDevice(
            CreateDeviceInput(
              name: snapshot.name,
              manufacturer: snapshot.manufacturer ?? 'Bluetooth LE Device',
              model: snapshot.model ?? 'Standard GATT',
              hardwareIdentifier: snapshot.remoteId,
              protocol: snapshot.isSupportedGatt
                  ? WearableProtocol.ble
                  : WearableProtocol.sdk,
              status: snapshot.isSupportedGatt
                  ? WearableStatus.connected
                  : WearableStatus.unsupported,
              batteryLevel: snapshot.batteryLevel,
              firmwareVersion: snapshot.firmwareVersion,
            ),
          );

      if (snapshot.isSupportedGatt && snapshot.heartRateReadings.isNotEmpty) {
        ref.read(bleGattProviderInstance).cacheSnapshot(snapshot);
        await ref.read(wearableSyncOrchestratorProvider).syncFromProvider(
              providerId: 'ble_gatt',
              window: WearableSyncWindow.lastHours(1),
              deviceId: registered.id,
            );
      }

      if (!mounted) return;
      WearSyncFeedback.showSuccess(
        context,
        snapshot.isSupportedGatt
            ? '${registered.name} paired via BLE GATT.'
            : '${registered.name} saved as Unsupported Hardware.',
      );
      context.pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Failed to save BLE device to your account.',
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isReady = _adapterStatus == BleAdapterStatus.ready;

    return Scaffold(
      appBar: AppBar(title: const Text('Bluetooth LE Scanner')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
          children: [
            WearSyncCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Standard GATT Profiles Only',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'WearSync discovers peripherals exposing standard Heart Rate (0x180D), Battery (0x180F), and Device Information (0x180A) characteristics. Proprietary encrypted watches are flagged as Unsupported.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_checkingStatus)
              const WearSyncSkeleton(height: 110)
            else ...[
              _AdapterStatusCard(
                status: _adapterStatus ?? BleAdapterStatus.unsupportedHardware,
                isScanning: _isScanning,
                onRequestPermission: _requestPermissions,
                onRecheck: _checkAdapter,
                onStartScan: _startScan,
                onStopScan: _stopScan,
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                WearSyncCard(
                  child: Text(
                    _statusMessage!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
              if (_isInspecting) ...[
                const SizedBox(height: AppSpacing.md),
                WearSyncCard(
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Connecting and inspecting GATT services...',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_inspectedSnapshot != null) ...[
                const SizedBox(height: AppSpacing.md),
                _InspectedDeviceCard(
                  snapshot: _inspectedSnapshot!,
                  isSaving: _isSaving,
                  onSave: () => _saveInspectedDevice(_inspectedSnapshot!),
                ),
              ],
              if (isReady && _discovered.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Nearby Peripherals (${_discovered.length})',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final device in _discovered) ...[
                  WearSyncCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(
                          device.hasSupportedGattHint
                              ? Icons.bluetooth_connected_outlined
                              : Icons.bluetooth_searching_outlined,
                          color: device.hasSupportedGattHint
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                device.name,
                                style: theme.textTheme.titleSmall,
                              ),
                              Text(
                                '${device.remoteId} · ${device.rssi} dBm',
                                style: AppTypography.tabularNumbers(
                                  theme.textTheme.bodySmall!,
                                ),
                              ),
                              Text(
                                device.hasSupportedGattHint
                                    ? 'Advertises standard GATT Health/Battery service'
                                    : 'Tap Inspect to verify GATT services',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        WearSyncButton(
                          label: 'Inspect',
                          fullWidth: false,
                          variant: WearSyncButtonVariant.outlined,
                          onPressed: _isInspecting
                              ? null
                              : () => _inspectDevice(device),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AdapterStatusCard extends StatelessWidget {
  const _AdapterStatusCard({
    required this.status,
    required this.isScanning,
    required this.onRequestPermission,
    required this.onRecheck,
    required this.onStartScan,
    required this.onStopScan,
  });

  final BleAdapterStatus status;
  final bool isScanning;
  final VoidCallback onRequestPermission;
  final VoidCallback onRecheck;
  final VoidCallback onStartScan;
  final VoidCallback onStopScan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (title, subtitle, color) = switch (status) {
      BleAdapterStatus.ready => (
          isScanning ? 'Scanning for BLE Wearables...' : 'Bluetooth LE Ready',
          'Keep your wearable awake and within 2 meters.',
          isDark ? AppColors.secondaryDark : AppColors.secondary,
        ),
      BleAdapterStatus.bluetoothOff => (
          'Bluetooth Radio Is Off',
          'Enable Bluetooth on your phone, then tap Refresh Status.',
          isDark ? AppColors.accentDark : AppColors.warningLight,
        ),
      BleAdapterStatus.permissionDenied => (
          'Bluetooth Permission Required',
          'Grant Bluetooth Scan & Connect permissions (no location tracking used).',
          theme.colorScheme.primary,
        ),
      BleAdapterStatus.permanentlyDenied => (
          'Permission Disabled in Settings',
          'Open Android/iOS app settings and allow Nearby Devices / Bluetooth.',
          theme.colorScheme.error,
        ),
      BleAdapterStatus.unsupportedHardware => (
          'Bluetooth LE Unavailable',
          'This runtime or device does not expose BLE hardware.',
          theme.colorScheme.onSurfaceVariant,
        ),
    };

    return WearSyncCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(color: color),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: theme.textTheme.bodySmall),
          if (isScanning) ...[
            const SizedBox(height: AppSpacing.sm),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: AppSpacing.md),
          if (status == BleAdapterStatus.ready)
            WearSyncButton(
              label: isScanning ? 'Stop Scanning' : 'Scan Nearby Wearables',
              icon: isScanning
                  ? Icons.stop_circle_outlined
                  : Icons.bluetooth_searching_outlined,
              variant: isScanning
                  ? WearSyncButtonVariant.outlined
                  : WearSyncButtonVariant.primary,
              onPressed: isScanning ? onStopScan : onStartScan,
            )
          else if (status == BleAdapterStatus.permissionDenied)
            WearSyncButton(
              label: 'Grant Bluetooth Permissions',
              icon: Icons.verified_user_outlined,
              onPressed: onRequestPermission,
            )
          else
            WearSyncButton(
              label: 'Refresh Bluetooth Status',
              variant: WearSyncButtonVariant.outlined,
              icon: Icons.refresh,
              onPressed: onRecheck,
            ),
        ],
      ),
    );
  }
}

class _InspectedDeviceCard extends StatelessWidget {
  const _InspectedDeviceCard({
    required this.snapshot,
    required this.isSaving,
    required this.onSave,
  });

  final BleConnectedSnapshot snapshot;
  final bool isSaving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            snapshot.isSupportedGatt
                ? 'Compatible GATT Wearable Found'
                : 'Unsupported Proprietary Peripheral',
            style: theme.textTheme.titleMedium?.copyWith(
              color: snapshot.isSupportedGatt
                  ? theme.colorScheme.secondary
                  : theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${snapshot.name} (${snapshot.remoteId})',
            style: theme.textTheme.bodyMedium,
          ),
          if (snapshot.manufacturer != null || snapshot.model != null) ...[
            const SizedBox(height: 4),
            Text(
              'Hardware: ${snapshot.manufacturer ?? 'Unknown'} · ${snapshot.model ?? 'Unknown'}',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (snapshot.batteryLevel != null) ...[
            const SizedBox(height: 4),
            Text(
              'Battery Level: ${snapshot.batteryLevel}%',
              style: AppTypography.tabularNumbers(theme.textTheme.bodySmall!),
            ),
          ],
          if (snapshot.heartRateReadings.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Measured Heart Rate: ${snapshot.heartRateReadings.first.bpm} BPM (${DataProvenance.bleGatt.displayLabel})',
              style: AppTypography.tabularNumbers(theme.textTheme.bodySmall!),
            ),
          ],
          if (snapshot.unsupportedReason != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${snapshot.unsupportedReason} Enable Android Health Connect or Apple HealthKit export in the manufacturer app instead.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          WearSyncButton(
            label: snapshot.isSupportedGatt
                ? 'Save & Sync Device'
                : 'Save as Unsupported Device',
            variant: snapshot.isSupportedGatt
                ? WearSyncButtonVariant.primary
                : WearSyncButtonVariant.outlined,
            isLoading: isSaving,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}
