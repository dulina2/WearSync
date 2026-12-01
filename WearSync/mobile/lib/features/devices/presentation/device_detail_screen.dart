import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/device_models.dart';
import 'devices_controller.dart';

/// Phase 11 Device Detail view displaying hardware metadata, connection event
/// history, sync audit logs, and Sync / Reconnect / Disconnect / Remove actions.
class DeviceDetailScreen extends ConsumerStatefulWidget {
  const DeviceDetailScreen({
    super.key,
    required this.deviceId,
  });

  final String deviceId;

  @override
  ConsumerState<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends ConsumerState<DeviceDetailScreen> {
  bool _isActionRunning = false;

  Future<void> _syncDevice(WearableDevice device) async {
    setState(() => _isActionRunning = true);
    try {
      await ref.read(devicesControllerProvider.notifier).syncDevice(device.id);
      if (!mounted) return;
      WearSyncFeedback.showSuccess(context, '${device.name} synced.');
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isActionRunning = false);
    }
  }

  Future<void> _toggleConnection(WearableDevice device) async {
    setState(() => _isActionRunning = true);
    try {
      final controller = ref.read(devicesControllerProvider.notifier);
      if (device.status == WearableStatus.connected) {
        await controller.disconnectDevice(device.id);
        if (!mounted) return;
        WearSyncFeedback.showSuccess(context, '${device.name} disconnected.');
      } else {
        await controller.reconnectDevice(device.id);
        if (!mounted) return;
        WearSyncFeedback.showSuccess(context, '${device.name} reconnected.');
      }
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isActionRunning = false);
    }
  }

  Future<void> _confirmRemove(WearableDevice device) async {
    final confirmed = await showWearSyncConfirmDialog(
      context,
      title: 'Remove ${device.name}?',
      message:
          'This removes the wearable from your active devices list. Historical synced activity records remain in your account.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isActionRunning = true);
    try {
      await ref.read(devicesControllerProvider.notifier).removeDevice(device.id);
      if (!mounted) return;
      WearSyncFeedback.showSuccess(context, '${device.name} removed.');
      context.pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _isActionRunning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(deviceDetailProvider(widget.deviceId));
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Device Details')),
      body: SafeArea(
        child: detailAsync.when(
          loading: () => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: Column(
              children: const [
                WearSyncSkeleton(height: 150),
                SizedBox(height: AppSpacing.md),
                WearSyncSkeleton(height: 110),
              ],
            ),
          ),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: WearSyncErrorView(
              title: 'Unable to Load Device',
              message: error is AppFailure ? error.message : error.toString(),
              onRetry: () => ref.invalidate(deviceDetailProvider(widget.deviceId)),
            ),
          ),
          data: (device) {
            final lastSync = device.lastSyncedAt != null
                ? DateFormat('MMM d, yyyy · HH:mm')
                    .format(device.lastSyncedAt!.toLocal())
                : 'Never';
            final isUnsupported = device.status == WearableStatus.unsupported;
            final isConnected = device.status == WearableStatus.connected;

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(deviceDetailProvider(widget.deviceId));
                await ref.read(deviceDetailProvider(widget.deviceId).future);
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                children: [
                  WearSyncCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    device.name,
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${device.manufacturer} · ${device.model}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              device.status.displayLabel,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: isUnsupported
                                    ? theme.colorScheme.error
                                    : (isConnected
                                        ? (isDark
                                            ? AppColors.secondaryDark
                                            : AppColors.secondary)
                                        : theme.colorScheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _MetadataRow(
                          label: 'Protocol',
                          value: device.protocol.displayLabel,
                        ),
                        _MetadataRow(
                          label: 'Hardware ID',
                          value: device.hardwareIdentifier,
                        ),
                        _MetadataRow(
                          label: 'Battery',
                          value: device.batteryLevel != null
                              ? '${device.batteryLevel}%'
                              : 'Unavailable',
                        ),
                        _MetadataRow(
                          label: 'Firmware',
                          value: device.firmwareVersion ?? 'Not reported',
                        ),
                        _MetadataRow(
                          label: 'Last Sync',
                          value: lastSync,
                        ),
                      ],
                    ),
                  ),
                  if (isUnsupported) ...[
                    const SizedBox(height: AppSpacing.md),
                    WearSyncCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Why Direct Sync Is Unavailable',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'This hardware does not expose standard BLE GATT health characteristics or an open SDK. To import steps, heart rate, or sleep without proprietary access, enable export from the manufacturer app into Android Health Connect or Apple HealthKit.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      if (!isUnsupported) ...[
                        Expanded(
                          child: WearSyncButton(
                            label: 'Sync Now',
                            icon: Icons.sync_outlined,
                            isLoading: _isActionRunning,
                            onPressed: () => _syncDevice(device),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: WearSyncButton(
                            label: isConnected ? 'Disconnect' : 'Reconnect',
                            variant: WearSyncButtonVariant.outlined,
                            isLoading: _isActionRunning,
                            onPressed: () => _toggleConnection(device),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  WearSyncButton(
                    label: 'Remove Device',
                    icon: Icons.delete_outline,
                    variant: WearSyncButtonVariant.destructive,
                    isLoading: _isActionRunning,
                    onPressed: () => _confirmRemove(device),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Recent Sync Logs',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (device.syncLogs.isEmpty)
                    WearSyncCard(
                      child: Text(
                        'No synchronization runs recorded yet.',
                        style: theme.textTheme.bodySmall,
                      ),
                    )
                  else
                    for (final log in device.syncLogs) ...[
                      WearSyncCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${log.status} · ${log.dataSource}',
                                    style: theme.textTheme.labelLarge,
                                  ),
                                  Text(
                                    DateFormat('MMM d, HH:mm')
                                        .format(log.startedAt.toLocal()),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${log.recordsSynced} records',
                              style: AppTypography.tabularNumbers(
                                theme.textTheme.bodyMedium!,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Connection History',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (device.connections.isEmpty)
                    WearSyncCard(
                      child: Text(
                        'No connection events recorded yet.',
                        style: theme.textTheme.bodySmall,
                      ),
                    )
                  else
                    for (final evt in device.connections) ...[
                      WearSyncCard(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                evt.errorCode != null
                                    ? '${evt.eventType} (${evt.errorCode})'
                                    : evt.eventType,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            Text(
                              DateFormat('MMM d, HH:mm')
                                  .format(evt.occurredAt.toLocal()),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.tabularNumbers(theme.textTheme.bodyMedium!),
            ),
          ),
        ],
      ),
    );
  }
}
