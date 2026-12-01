import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/activity_models.dart';
import 'activity_controller.dart';

/// Phase 15 Activity Record Detail view with full metrics, provenance, and deletion.
class ActivityDetailScreen extends ConsumerStatefulWidget {
  const ActivityDetailScreen({
    super.key,
    required this.activityId,
  });

  final String activityId;

  @override
  ConsumerState<ActivityDetailScreen> createState() =>
      _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends ConsumerState<ActivityDetailScreen> {
  bool _deleting = false;

  Future<void> _confirmDelete(ActivityRecordItem record) async {
    final confirmed = await showWearSyncConfirmDialog(
      context,
      title: 'Delete Activity Entry?',
      message:
          'This removes this entry from your activity history and updates daily summaries.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref
          .read(activityHistoryControllerProvider.notifier)
          .deleteRecord(record.id);
      if (!mounted) return;
      WearSyncFeedback.showSuccess(context, 'Activity entry deleted.');
      context.pop();
    } on AppFailure catch (e) {
      if (!mounted) return;
      WearSyncFeedback.showError(context, e.message);
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(activityDetailProvider(widget.activityId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Activity Details')),
      body: SafeArea(
        child: detailAsync.when(
          loading: () => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: const WearSyncSkeleton(height: 180),
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: WearSyncErrorView(
              title: 'Unable to Load Record',
              message: err is AppFailure ? err.message : err.toString(),
              onRetry: () =>
                  ref.invalidate(activityDetailProvider(widget.activityId)),
            ),
          ),
          data: (record) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                WearSyncCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${NumberFormat('#,###').format(record.steps)} steps',
                        style: AppTypography.tabularNumbers(
                          theme.textTheme.headlineMedium!,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      DataSourceLabel(provenance: record.provenance),
                      const SizedBox(height: AppSpacing.md),
                      _DetailRow(
                        label: 'Distance',
                        value:
                            '${(record.distanceMeters / 1000).toStringAsFixed(2)} km',
                      ),
                      _DetailRow(
                        label: 'Active Minutes',
                        value: '${record.activeMinutes} min',
                      ),
                      if (record.caloriesKcal != null)
                        _DetailRow(
                          label: 'Calories',
                          value: '${record.caloriesKcal!.round()} kcal',
                        ),
                      _DetailRow(
                        label: 'Start',
                        value: DateFormat('MMM d, yyyy · HH:mm')
                            .format(record.recordedStartAt.toLocal()),
                      ),
                      _DetailRow(
                        label: 'End',
                        value: DateFormat('MMM d, yyyy · HH:mm')
                            .format(record.recordedEndAt.toLocal()),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                WearSyncButton(
                  label: 'Delete Activity Entry',
                  icon: Icons.delete_outline,
                  variant: WearSyncButtonVariant.destructive,
                  isLoading: _deleting,
                  onPressed: () => _confirmDelete(record),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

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
          Text(
            value,
            style: AppTypography.tabularNumbers(theme.textTheme.bodyMedium!),
          ),
        ],
      ),
    );
  }
}
