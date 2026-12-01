import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../routes/app_router.dart';
import '../domain/device_models.dart';
import 'devices_controller.dart';

/// Phase 11 Device Management Hub: lists paired wearables, shows protocol &
/// connection states with icon + text indicators, battery & last sync time,
/// compatibility notices for unsupported devices, and quick Sync/Reconnect actions.
class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends ConsumerState<DevicesScreen> {
  final Set<String> _busyDeviceIds = <String>{};

  Future<void> _handleSync(WearableDevice device) async {
    if (!device.status.canSync) {
      WearSyncFeedback.showError(
        context,
        'Unsupported hardware cannot sync directly. Use Health Connect or HealthKit if available.',
      );
      return;
    }

    setState(() => _busyDeviceIds.add(device.id));
    try {
      await ref.read(devicesControllerProvider.notifier).syncDevice(device.id);
      if (!mounted) return;
      WearSyncFeedback.showSuccess(
        context,
        '${device.name} sync recorded.',
      );
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, 'Failed to sync ${device.name}.');
    } finally {
      if (mounted) {
        setState(() => _busyDeviceIds.remove(device.id));
      }
    }
  }

  Future<void> _handleReconnect(WearableDevice device) async {
    setState(() => _busyDeviceIds.add(device.id));
    try {
      await ref
          .read(devicesControllerProvider.notifier)
          .reconnectDevice(device.id);
      if (!mounted) return;
      WearSyncFeedback.showSuccess(context, '${device.name} reconnected.');
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Unable to reconnect ${device.name}.',
      );
    } finally {
      if (mounted) {
        setState(() => _busyDeviceIds.remove(device.id));
      }
    }
  }

  Future<void> _handleDisconnect(WearableDevice device) async {
    setState(() => _busyDeviceIds.add(device.id));
    try {
      await ref
          .read(devicesControllerProvider.notifier)
          .disconnectDevice(device.id);
      if (!mounted) return;
      WearSyncFeedback.showSuccess(context, '${device.name} disconnected.');
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } catch (_) {
      if (!mounted) return;
      WearSyncFeedback.showError(
        context,
        'Unable to disconnect ${device.name}.',
      );
    } finally {
      if (mounted) {
        setState(() => _busyDeviceIds.remove(device.id));
      }
    }
  }

  void _showCompatibilitySheet() {
    showWearSyncBottomSheet<void>(
      context,
      title: 'Wearable Compatibility & Troubleshooting',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in supportedDeviceCatalog) ...[
            Text(
              item.title,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              item.capabilitiesSummary,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const Divider(),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'If Bluetooth pairing fails: keep Bluetooth enabled, grant Nearby Devices permission, stay within 2 meters, and avoid proprietary vendor-locked pairing modes.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(devicesControllerProvider);
    final controller = ref.read(devicesControllerProvider.notifier);
    final isOnline = ref.watch(connectivityStreamProvider).valueOrNull ?? true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Devices'),
        actions: [
          IconButton(
            tooltip: 'Compatibility & Troubleshooting',
            onPressed: _showCompatibilitySheet,
            icon: const Icon(Icons.help_outline),
          ),
          IconButton(
            tooltip: 'Pair Device',
            onPressed: () => context.push(AppRoutes.devicePair),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.devicePair),
        icon: const Icon(Icons.bluetooth_searching_outlined),
        label: const Text('Pair Device'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.md,
              AppSpacing.screenHorizontal,
              96,
            ),
            children: [
              if (!isOnline) ...[
                WearSyncOfflineBanner(onRetrySync: controller.refresh),
                const SizedBox(height: AppSpacing.md),
              ],
              devicesAsync.when(
                loading: () => const _DevicesLoadingSkeleton(),
                error: (error, _) {
                  final message =
                      error is AppFailure ? error.message : error.toString();
                  return WearSyncErrorView(
                    title: 'Unable to Load Devices',
                    message: message,
                    onRetry: controller.refresh,
                  );
                },
                data: (devices) {
                  if (devices.isEmpty) {
                    return WearSyncEmptyView(
                      icon: Icons.watch_outlined,
                      title: 'No Wearables Paired Yet',
                      message:
                          'Connect a supported Bluetooth Low Energy wearable or enable Health Connect / Apple HealthKit.',
                      actionLabel: 'Pair Device',
                      onAction: () => context.push(AppRoutes.devicePair),
                    );
                  }

                  final connectedCount = devices
                      .where((d) => d.status == WearableStatus.connected)
                      .length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SummaryRow(
                        totalCount: devices.length,
                        connectedCount: connectedCount,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (final device in devices) ...[
                        _DeviceCard(
                          device: device,
                          isBusy: _busyDeviceIds.contains(device.id),
                          onOpenDetail: () =>
                              context.push('/devices/${device.id}'),
                          onSync: () => _handleSync(device),
                          onReconnect: () => _handleReconnect(device),
                          onDisconnect: () => _handleDisconnect(device),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              WearSyncCard(
                onTap: () => context.push(AppRoutes.healthConnect),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: const Icon(
                        Icons.health_and_safety_outlined,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Android Health Connect',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            'Sync authorized steps, heart rate, sleep, and workouts.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              WearSyncCard(
                onTap: () => context.push(AppRoutes.bleScanner),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      child: const Icon(
                        Icons.bluetooth_searching_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan Bluetooth LE Wearables',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            'Pair standard GATT heart-rate & battery straps.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.totalCount,
    required this.connectedCount,
  });

  final int totalCount;
  final int connectedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.devices_other_outlined,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$connectedCount of $totalCount registered wearable${totalCount == 1 ? '' : 's'} connected',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.isBusy,
    required this.onOpenDetail,
    required this.onSync,
    required this.onReconnect,
    required this.onDisconnect,
  });

  final WearableDevice device;
  final bool isBusy;
  final VoidCallback onOpenDetail;
  final VoidCallback onSync;
  final VoidCallback onReconnect;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statusStyle = _statusPresentation(device.status, isDark, theme);
    final syncLabel = device.lastSyncedAt != null
        ? DateFormat('MMM d, HH:mm').format(device.lastSyncedAt!.toLocal())
        : 'Never synced';

    return WearSyncCard(
      onTap: onOpenDetail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusStyle.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(
                  _protocolIcon(device.protocol),
                  color: statusStyle.color,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${device.manufacturer} · ${device.model}',
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusStyle.icon, size: 16, color: statusStyle.color),
                  const SizedBox(width: 4),
                  Text(
                    device.status.displayLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: statusStyle.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              DataSourceLabel(
                provenance: device.protocol.provenance,
                syncedAtLabel: syncLabel,
              ),
              if (device.batteryLevel != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      device.batteryLevel! >= 25
                          ? Icons.battery_std_outlined
                          : Icons.battery_alert_outlined,
                      size: 16,
                      color: device.batteryLevel! >= 25
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.error,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${device.batteryLevel}%',
                      style: AppTypography.tabularNumbers(
                        theme.textTheme.bodySmall!,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (device.status == WearableStatus.unsupported) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadii.sm),
                border: Border.all(
                  color: theme.colorScheme.error.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                'Unsupported device protocol. Direct GATT/API sync is disabled; check Android Health Connect or Apple HealthKit export.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (device.status == WearableStatus.disconnected ||
                  device.status == WearableStatus.failed)
                Expanded(
                  child: WearSyncButton(
                    label: 'Reconnect',
                    icon: Icons.link_outlined,
                    variant: WearSyncButtonVariant.secondary,
                    isLoading: isBusy,
                    onPressed: onReconnect,
                  ),
                )
              else if (device.status.canSync)
                Expanded(
                  child: WearSyncButton(
                    label: 'Sync Now',
                    icon: Icons.sync_outlined,
                    variant: WearSyncButtonVariant.primary,
                    isLoading: isBusy,
                    onPressed: onSync,
                  ),
                ),
              if (device.status == WearableStatus.connected) ...[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: WearSyncButton(
                    label: 'Disconnect',
                    variant: WearSyncButtonVariant.outlined,
                    isLoading: isBusy,
                    onPressed: onDisconnect,
                  ),
                ),
              ],
              if (!device.status.canSync)
                Expanded(
                  child: WearSyncButton(
                    label: 'View Compatibility Details',
                    variant: WearSyncButtonVariant.outlined,
                    onPressed: onOpenDetail,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DevicesLoadingSkeleton extends StatelessWidget {
  const _DevicesLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        WearSyncCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              WearSyncSkeleton(height: 18, width: 180),
              SizedBox(height: AppSpacing.sm),
              WearSyncSkeleton(height: 14, width: 220),
              SizedBox(height: AppSpacing.md),
              WearSyncSkeleton(height: 44),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        WearSyncCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              WearSyncSkeleton(height: 18, width: 160),
              SizedBox(height: AppSpacing.sm),
              WearSyncSkeleton(height: 14, width: 200),
              SizedBox(height: AppSpacing.md),
              WearSyncSkeleton(height: 44),
            ],
          ),
        ),
      ],
    );
  }
}

IconData _protocolIcon(WearableProtocol protocol) {
  return switch (protocol) {
    WearableProtocol.ble => Icons.bluetooth_connected_outlined,
    WearableProtocol.healthConnect => Icons.health_and_safety_outlined,
    WearableProtocol.healthKit => Icons.favorite_outline,
    WearableProtocol.sdk => Icons.developer_board_outlined,
    WearableProtocol.demo => Icons.science_outlined,
  };
}

({Color color, IconData icon}) _statusPresentation(
  WearableStatus status,
  bool isDark,
  ThemeData theme,
) {
  return switch (status) {
    WearableStatus.connected => (
        color: isDark ? AppColors.secondaryDark : AppColors.secondary,
        icon: Icons.check_circle_outline,
      ),
    WearableStatus.connecting ||
    WearableStatus.pairing ||
    WearableStatus.synchronizing => (
        color: theme.colorScheme.primary,
        icon: Icons.sync_outlined,
      ),
    WearableStatus.disconnected => (
        color: theme.colorScheme.onSurfaceVariant,
        icon: Icons.link_off_outlined,
      ),
    WearableStatus.failed => (
        color: isDark ? AppColors.accentDark : AppColors.warningLight,
        icon: Icons.warning_amber_outlined,
      ),
    WearableStatus.unsupported => (
        color: theme.colorScheme.error,
        icon: Icons.block_outlined,
      ),
  };
}
