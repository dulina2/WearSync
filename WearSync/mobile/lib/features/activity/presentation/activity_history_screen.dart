import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/activity_models.dart';
import 'activity_controller.dart';
import 'manual_entry_sheet.dart';

/// Phase 15 Paginated & Filterable Activity History view.
class ActivityHistoryScreen extends ConsumerWidget {
  const ActivityHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final historyAsync = ref.watch(activityHistoryControllerProvider);
    final controller = ref.read(activityHistoryControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity History'),
        actions: [
          IconButton(
            tooltip: 'Log Activity',
            onPressed: () => showManualActivitySheet(context),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: historyAsync.when(
          loading: () => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: Column(
              children: const [
                WearSyncSkeleton(height: 52),
                SizedBox(height: AppSpacing.md),
                WearSyncSkeleton(height: 84),
                SizedBox(height: AppSpacing.sm),
                WearSyncSkeleton(height: 84),
              ],
            ),
          ),
          error: (error, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: WearSyncErrorView(
              title: 'Unable to Load History',
              message: error is AppFailure ? error.message : error.toString(),
              onRetry: controller.refresh,
            ),
          ),
          data: (state) {
            return RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                children: [
                  // Date Range Switcher
                  SegmentedButton<ActivityDateRangeFilter>(
                    segments: ActivityDateRangeFilter.values
                        .map(
                          (f) => ButtonSegment<ActivityDateRangeFilter>(
                            value: f,
                            label: Text(f.label),
                          ),
                        )
                        .toList(),
                    selected: {state.range},
                    onSelectionChanged: (selected) {
                      controller.setFilters(range: selected.first);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  // Data Provenance Filter
                  DropdownButtonFormField<DataProvenance?>(
                    value: state.sourceFilter,
                    decoration: const InputDecoration(
                      labelText: 'Filter by Data Source',
                    ),
                    items: const [
                      DropdownMenuItem<DataProvenance?>(
                        value: null,
                        child: Text('All Data Sources'),
                      ),
                      DropdownMenuItem<DataProvenance?>(
                        value: DataProvenance.healthConnect,
                        child: Text('Health Connect'),
                      ),
                      DropdownMenuItem<DataProvenance?>(
                        value: DataProvenance.bleGatt,
                        child: Text('Bluetooth LE'),
                      ),
                      DropdownMenuItem<DataProvenance?>(
                        value: DataProvenance.manual,
                        child: Text('Manual Entry'),
                      ),
                    ],
                    onChanged: (value) {
                      controller.setFilters(
                        sourceFilter: value,
                        clearSourceFilter: value == null,
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Text(
                    '${state.pagination.total} record${state.pagination.total == 1 ? '' : 's'} found',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),

                  if (state.records.isEmpty)
                    WearSyncEmptyView(
                      icon: Icons.history_toggle_off_outlined,
                      title: 'No Matching Records',
                      message:
                          'Try expanding the date range or switching the data source filter.',
                      actionLabel: 'Log Manual Activity',
                      onAction: () => showManualActivitySheet(context),
                    )
                  else ...[
                    for (final record in state.records) ...[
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
                                    syncedAtLabel: DateFormat('MMM d, yyyy · HH:mm')
                                        .format(record.recordedStartAt.toLocal()),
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
                    if (state.pagination.hasMore) ...[
                      const SizedBox(height: AppSpacing.md),
                      WearSyncButton(
                        label: 'Load More History',
                        variant: WearSyncButtonVariant.outlined,
                        isLoading: state.isLoadingMore,
                        onPressed: controller.loadMore,
                      ),
                    ],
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
