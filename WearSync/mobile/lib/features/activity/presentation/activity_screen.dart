import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import 'activity_controller.dart';
import 'manual_entry_sheet.dart';

/// Phase 15 Activity Tracking Hub: recent synced/manual activity records,
/// logged workouts, manual activity/workout entry, and Goals/History shortcuts.
class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final historyAsync = ref.watch(activityHistoryControllerProvider);
    final controller = ref.read(activityHistoryControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          IconButton(
            tooltip: 'Full Activity History',
            onPressed: () => context.push(AppRoutes.activityHistory),
            icon: const Icon(Icons.history_outlined),
          ),
          IconButton(
            tooltip: 'Goals',
            onPressed: () => context.push(AppRoutes.goals),
            icon: const Icon(Icons.flag_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              Row(
                children: [
                  Expanded(
                    child: WearSyncButton(
                      label: 'Log Activity',
                      icon: Icons.add_circle_outline,
                      onPressed: () => showManualActivitySheet(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: WearSyncButton(
                      label: 'Log Workout',
                      icon: Icons.fitness_center_outlined,
                      variant: WearSyncButtonVariant.secondary,
                      onPressed: () => showManualWorkoutSheet(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: WearSyncButton(
                      label: 'Full History',
                      icon: Icons.history_outlined,
                      variant: WearSyncButtonVariant.outlined,
                      onPressed: () => context.push(AppRoutes.activityHistory),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: WearSyncButton(
                      label: 'Manage Goals',
                      icon: Icons.flag_outlined,
                      variant: WearSyncButtonVariant.outlined,
                      onPressed: () => context.push(AppRoutes.goals),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              historyAsync.when(
                loading: () => Column(
                  children: const [
                    WearSyncSkeleton(height: 96),
                    SizedBox(height: AppSpacing.sm),
                    WearSyncSkeleton(height: 96),
                  ],
                ),
                error: (err, _) => WearSyncErrorView(
                  title: 'Unable to Load Activity',
                  message: err is AppFailure ? err.message : err.toString(),
                  onRetry: controller.refresh,
                ),
                data: (state) {
                  if (state.records.isEmpty && state.workouts.isEmpty) {
                    return WearSyncEmptyView(
                      icon: Icons.directions_walk_outlined,
                      title: 'No Activity Logged Yet',
                      message:
                          'Sync a connected wearable or tap Log Activity above to record steps and workouts manually.',
                      actionLabel: 'Log Activity',
                      onAction: () => showManualActivitySheet(context),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state.workouts.isNotEmpty) ...[
                        Text(
                          'Recent Workouts',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final workout in state.workouts.take(3)) ...[
                          WearSyncCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.secondary
                                        .withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.md),
                                  ),
                                  child: const Icon(
                                    Icons.fitness_center_outlined,
                                    color: AppColors.secondary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        workout.workoutType,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      DataSourceLabel(
                                        provenance: workout.provenance,
                                        syncedAtLabel: DateFormat('MMM d, HH:mm')
                                            .format(workout.startedAt.toLocal()),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${workout.durationMinutes} min',
                                  style: AppTypography.tabularNumbers(
                                    theme.textTheme.titleSmall!,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Activity Records',
                            style: theme.textTheme.titleMedium,
                          ),
                          TextButton(
                            onPressed: () =>
                                context.push(AppRoutes.activityHistory),
                            child: const Text('View All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final record in state.records.take(5)) ...[
                        WearSyncCard(
                          onTap: () => context.push('/activity/${record.id}'),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${NumberFormat('#,###').format(record.steps)} steps',
                                      style: AppTypography.tabularNumbers(
                                        theme.textTheme.titleMedium!,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    DataSourceLabel(
                                      provenance: record.provenance,
                                      syncedAtLabel: DateFormat('MMM d, HH:mm')
                                          .format(
                                        record.recordedStartAt.toLocal(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${(record.distanceMeters / 1000).toStringAsFixed(2)} km',
                                    style: AppTypography.tabularNumbers(
                                      theme.textTheme.bodyMedium!,
                                    ),
                                  ),
                                  Text(
                                    '${record.activeMinutes} min',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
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
