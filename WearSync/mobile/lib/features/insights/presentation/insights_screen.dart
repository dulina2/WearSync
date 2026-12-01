import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import 'insights_controller.dart';

/// Phase 18 AI Insights Dashboard: weekly informational summaries, real 7-day
/// metric snapshot, conversation history, and privacy/offline guards.
class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  bool _generating = false;

  Future<void> _generateSummary() async {
    setState(() => _generating = true);
    try {
      await ref
          .read(insightsControllerProvider.notifier)
          .generateWeeklySummary();
      if (mounted) {
        WearSyncFeedback.showSuccess(
          context,
          'Weekly AI insight summary generated.',
        );
      }
    } catch (e) {
      if (mounted) {
        WearSyncFeedback.showError(
          context,
          e is AppFailure ? e.message : 'Unable to generate AI insight.',
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final insightsAsync = ref.watch(insightsControllerProvider);
    final controller = ref.read(insightsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Insights'),
        actions: [
          IconButton(
            tooltip: 'Open AI Chat',
            onPressed: () => context.push(AppRoutes.aiChat),
            icon: const Icon(Icons.chat_bubble_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: [
              WearSyncCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_outlined,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Informational AI Insights',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      insightsAsync.valueOrNull?.disclaimer ??
                          AppConstants.healthDisclaimer,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              insightsAsync.when(
                loading: () => Column(
                  children: const [
                    WearSyncSkeleton(height: 112),
                    SizedBox(height: AppSpacing.sm),
                    WearSyncSkeleton(height: 160),
                  ],
                ),
                error: (err, _) => WearSyncErrorView(
                  title: 'Unable to Load AI Insights',
                  message: err is AppFailure ? err.message : err.toString(),
                  onRetry: controller.refresh,
                ),
                data: (data) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (data.isCachedOffline) ...[
                        WearSyncOfflineBanner(onRetrySync: controller.refresh),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (!data.aiConsentGranted) ...[
                        WearSyncCard(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AI Processing Consent Paused',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Enable AI Insights consent in Privacy Settings to generate summaries or use chat.',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              WearSyncButton(
                                label: 'Open Privacy Settings',
                                variant: WearSyncButtonVariant.outlined,
                                onPressed: () =>
                                    context.push(AppRoutes.privacySettings),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      WearSyncCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '7-Day Context (Non-Demo Records)',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Total Steps',
                                    value: NumberFormat('#,###')
                                        .format(data.recentMetrics.totalSteps),
                                  ),
                                ),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Active Min',
                                    value:
                                        '${data.recentMetrics.totalActiveMinutes} min',
                                  ),
                                ),
                                Expanded(
                                  child: _MiniStat(
                                    label: 'Avg Sleep',
                                    value: data.recentMetrics.avgSleepMinutes !=
                                            null
                                        ? '${(data.recentMetrics.avgSleepMinutes! / 60).toStringAsFixed(1)} hrs'
                                        : '--',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: WearSyncButton(
                              label: 'Generate Weekly Insight',
                              icon: Icons.auto_awesome_outlined,
                              isLoading: _generating,
                              onPressed:
                                  data.aiConsentGranted && !data.isCachedOffline
                                      ? _generateSummary
                                      : null,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: WearSyncButton(
                              label: 'Ask AI Chat',
                              icon: Icons.chat_bubble_outline,
                              variant: WearSyncButtonVariant.secondary,
                              onPressed: data.aiConsentGranted
                                  ? () => context.push(AppRoutes.aiChat)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Saved Summaries',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (data.insights.isEmpty)
                        const WearSyncEmptyView(
                          icon: Icons.insights_outlined,
                          title: 'No AI Summaries Yet',
                          message:
                              'Tap Generate Weekly Insight to create an informational summary of your own synced records.',
                        )
                      else
                        for (final item in data.insights) ...[
                          WearSyncCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${item.periodType} SUMMARY',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM d, HH:mm')
                                          .format(item.generatedAt.toLocal()),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  item.summaryText,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                if (item.highlights.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  for (final h in item.highlights)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        '• $h',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                      if (data.conversations.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Recent Conversations',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final conv in data.conversations) ...[
                          WearSyncCard(
                            onTap: () => context.push(
                              '${AppRoutes.aiChat}?conversationId=${conv.id}',
                            ),
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.chat_bubble_outline,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    conv.title,
                                    style: theme.textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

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
          style: AppTypography.tabularNumbers(theme.textTheme.titleSmall!),
        ),
      ],
    );
  }
}
