import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../routes/app_router.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/dashboard_models.dart';
import 'dashboard_controller.dart';

/// Interactive Phase 10 Home Dashboard supporting Today, Yesterday, Weekly,
/// and Monthly views, pull-to-refresh, loading skeletons, offline cache,
/// empty/error states, and explicit Demo Data labeling.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authControllerProvider).user;
    final isOnline = ref.watch(connectivityStreamProvider).valueOrNull ?? true;
    final dashboardAsync = ref.watch(dashboardControllerProvider);
    final controller = ref.read(dashboardControllerProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              // Personalized Header with Avatar & Notification Action
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.14),
                    child: Text(
                      (user?.fullName.isNotEmpty ?? false)
                          ? user!.fullName[0].toUpperCase()
                          : 'W',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greetingText(),
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          user?.fullName ?? 'WearSync Member',
                          style: theme.textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => context.push(AppRoutes.notifications),
                    icon: const Icon(Icons.notifications_outlined),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              if (!isOnline ||
                  (dashboardAsync.valueOrNull?.summary?.isCachedOffline ??
                      false)) ...[
                WearSyncOfflineBanner(onRetrySync: controller.refresh),
                const SizedBox(height: AppSpacing.md),
              ],

              // Main Dashboard Async State
              dashboardAsync.when(
                loading: () => const _DashboardLoadingSkeleton(),
                error: (error, _) => Column(
                  children: [
                    WearSyncErrorView(
                      title: 'Unable to Load Activity',
                      message: error.toString(),
                      onRetry: controller.refresh,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncButton(
                      label: 'Preview Sample Demo Data',
                      variant: WearSyncButtonVariant.outlined,
                      onPressed: () => controller.toggleDemoPreview(true),
                    ),
                  ],
                ),
                data: (viewState) {
                  final summary = viewState.summary;
                  if (summary == null) {
                    return const SizedBox.shrink();
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Demo Data Warning Banner (Never presented as live telemetry)
                      if (summary.isDemo) ...[
                        _DemoPreviewBanner(
                          onExitDemo: () => controller.toggleDemoPreview(false),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      // Device Connection & Sync Status Card
                      _DeviceStatusCard(
                        device: summary.connectedDevice,
                        lastSyncedLabel: summary.lastSyncedLabel,
                        onConnectTap: () => context.go(AppRoutes.devices),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Timeframe Segmented Switcher
                      SegmentedButton<DashboardTimeframe>(
                        segments: DashboardTimeframe.values
                            .map(
                              (tf) => ButtonSegment<DashboardTimeframe>(
                                value: tf,
                                label: Text(tf.label),
                              ),
                            )
                            .toList(),
                        selected: {viewState.timeframe},
                        onSelectionChanged: (selected) {
                          controller.setTimeframe(selected.first);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),

                      if (summary.isEmpty && !summary.isDemo) ...[
                        WearSyncEmptyView(
                          icon: Icons.directions_walk_outlined,
                          title: 'No Activity Recorded Yet',
                          message:
                              'Pair a supported wearable, sync Health Connect, or preview sample demonstration data.',
                          actionLabel: 'Preview Demo Data',
                          onAction: () => controller.toggleDemoPreview(true),
                        ),
                      ] else ...[
                        // Steps, Goal Progress & Metrics Overview
                        _ActivityOverviewCard(summary: summary),
                        const SizedBox(height: AppSpacing.md),

                        // Interactive Activity Chart
                        WearSyncCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xxs,
                                children: [
                                  Text(
                                    '${viewState.timeframe.label} Activity Trend',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  DataSourceLabel(
                                    provenance: summary.provenance,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              WearSyncWeeklyBarChart(points: summary.series),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),

                      // Quick Actions Row
                      Text(
                        'Quick Actions',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: WearSyncButton(
                              label: 'Connect Device',
                              variant: WearSyncButtonVariant.outlined,
                              icon: Icons.watch_outlined,
                              onPressed: () => context.push(AppRoutes.devicePair),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: WearSyncButton(
                              label: 'History',
                              variant: WearSyncButtonVariant.outlined,
                              icon: Icons.history_outlined,
                              onPressed: () =>
                                  context.push(AppRoutes.activityHistory),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Expanded(
                            child: WearSyncButton(
                              label: 'Heart Rate',
                              variant: WearSyncButtonVariant.outlined,
                              icon: Icons.favorite_outline,
                              onPressed: () => context.push(AppRoutes.heartRate),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: WearSyncButton(
                              label: 'Sleep',
                              variant: WearSyncButtonVariant.outlined,
                              icon: Icons.bedtime_outlined,
                              onPressed: () => context.push(AppRoutes.sleep),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Recent Activity Records
                      Text(
                        'Recent Activity',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (summary.recentRecords.isEmpty)
                        WearSyncCard(
                          child: Text(
                            'No recent activity intervals for this timeframe.',
                            style: theme.textTheme.bodyMedium,
                          ),
                        )
                      else
                        ...summary.recentRecords.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                            child: WearSyncCard(
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${NumberFormat.decimalPattern().format(entry.steps)} steps',
                                          style: AppTypography.metricStyle(
                                            context,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        DataSourceLabel(
                                          provenance: entry.provenance,
                                          syncedAtLabel: DateFormat.jm()
                                              .format(entry.recordedStartAt),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${entry.activeMinutes} min',
                                    style: AppTypography.metricStyle(
                                      context,
                                      fontSize: 14,
                                      color: theme.colorScheme.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoPreviewBanner extends StatelessWidget {
  const _DemoPreviewBanner({required this.onExitDemo});

  final VoidCallback onExitDemo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.warningLight;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: accent),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Demo Data Preview active — sample values are not real wearable measurements.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          TextButton(
            onPressed: onExitDemo,
            child: const Text('Exit Demo'),
          ),
        ],
      ),
    );
  }
}

class _DeviceStatusCard extends StatelessWidget {
  const _DeviceStatusCard({
    required this.device,
    required this.lastSyncedLabel,
    required this.onConnectTap,
  });

  final DashboardDeviceSummary? device;
  final String? lastSyncedLabel;
  final VoidCallback onConnectTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      onTap: onConnectTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(Icons.watch_outlined, color: theme.colorScheme.primary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  device?.name ?? 'No Connected Wearable',
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  device != null
                      ? '${device!.statusLabel}${device!.batteryLevel != null ? ' · ${device!.batteryLevel}%' : ''}'
                      : (lastSyncedLabel ?? 'Tap to connect a compatible device'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _ActivityOverviewCard extends StatelessWidget {
  const _ActivityOverviewCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final distanceKm = (summary.totalDistanceMeters / 1000).toStringAsFixed(2);

    return WearSyncCard(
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
                      '${summary.timeframe.label} Steps',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      NumberFormat.decimalPattern().format(summary.totalSteps),
                      style: AppTypography.metricStyle(context, fontSize: 32),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    DataSourceLabel(
                      provenance: summary.provenance,
                      syncedAtLabel: summary.lastSyncedLabel,
                    ),
                  ],
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: summary.stepGoalProgress),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 500),
                builder: (context, value, _) {
                  final pct = (value * 100).round();
                  return Semantics(
                    label: 'Daily step goal $pct percent complete',
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: value,
                            strokeWidth: 6,
                            backgroundColor: theme.colorScheme.outline,
                          ),
                          ExcludeSemantics(
                            child: Text(
                              '$pct%',
                              style: AppTypography.metricStyle(
                                context,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Active Minutes',
                  value: '${summary.totalActiveMinutes} min',
                ),
              ),
              Expanded(
                child: _MetricTile(
                  label: 'Distance',
                  value: '$distanceKm km',
                ),
              ),
              Expanded(
                child: _MetricTile(
                  label: 'Daily Goal',
                  value: NumberFormat.decimalPattern()
                      .format(summary.dailyStepGoal),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.metricStyle(context, fontSize: 16),
        ),
      ],
    );
  }
}

class _DashboardLoadingSkeleton extends StatelessWidget {
  const _DashboardLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        WearSyncSkeleton(height: 76, borderRadius: AppRadii.lg),
        SizedBox(height: AppSpacing.md),
        WearSyncSkeleton(height: 168, borderRadius: AppRadii.lg),
        SizedBox(height: AppSpacing.md),
        WearSyncSkeleton(height: 220, borderRadius: AppRadii.lg),
      ],
    );
  }
}
