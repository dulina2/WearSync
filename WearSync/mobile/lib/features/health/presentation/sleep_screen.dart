import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../domain/health_models.dart';
import 'health_controller.dart';

/// Phase 16 Sleep Duration & Stage Breakdown Screen.
/// Always presents non-medical informational disclaimer and strict provenance.
class SleepScreen extends ConsumerWidget {
  const SleepScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final sleepAsync = ref.watch(sleepControllerProvider);
    final controller = ref.read(sleepControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sleep'),
        actions: [
          IconButton(
            tooltip: 'Log Sleep',
            onPressed: () => _showManualSleepSheet(context, controller),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: WearSyncResponsiveBody(
          child: RefreshIndicator(
            onRefresh: controller.refresh,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
              _SleepDisclaimerBanner(
                text: sleepAsync.valueOrNull?.summary.disclaimer ??
                    AppConstants.healthDisclaimer,
              ),
              const SizedBox(height: AppSpacing.md),
              sleepAsync.when(
                loading: () => Column(
                  children: const [
                    WearSyncSkeleton(height: 44),
                    SizedBox(height: AppSpacing.md),
                    WearSyncSkeleton(height: 120),
                    SizedBox(height: AppSpacing.md),
                    WearSyncSkeleton(height: 200),
                  ],
                ),
                error: (err, _) => Column(
                  children: [
                    WearSyncErrorView(
                      title: 'Unable to Load Sleep History',
                      message: err is AppFailure ? err.message : err.toString(),
                      onRetry: controller.refresh,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    WearSyncButton(
                      label: 'View Demo Preview',
                      variant: WearSyncButtonVariant.outlined,
                      onPressed: () => controller.toggleDemoPreview(true),
                    ),
                  ],
                ),
                data: (viewState) {
                  final summary = viewState.summary;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (summary.isCachedOffline) ...[
                        WearSyncOfflineBanner(onRetrySync: controller.refresh),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (summary.isDemo || viewState.showDemoPreview) ...[
                        _DemoSleepBanner(
                          onExitDemo: () => controller.toggleDemoPreview(false),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment<int>(value: 7, label: Text('7D')),
                          ButtonSegment<int>(value: 14, label: Text('14D')),
                          ButtonSegment<int>(value: 30, label: Text('30D')),
                        ],
                        selected: {viewState.days},
                        onSelectionChanged: (selected) {
                          controller.selectDays(selected.first);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (summary.isEmpty) ...[
                        WearSyncEmptyView(
                          icon: Icons.bedtime_outlined,
                          title: 'No Sleep Records Yet',
                          message:
                              'Sync sleep sessions from Health Connect, Apple HealthKit, or log sleep manually.',
                          actionLabel: 'Log Sleep Manually',
                          onAction: () =>
                              _showManualSleepSheet(context, controller),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: WearSyncButton(
                                label: 'Sync Wearable',
                                icon: Icons.watch_outlined,
                                variant: WearSyncButtonVariant.outlined,
                                onPressed: () => context.go(AppRoutes.devices),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: WearSyncButton(
                                label: 'View Demo Preview',
                                icon: Icons.visibility_outlined,
                                variant: WearSyncButtonVariant.outlined,
                                onPressed: () =>
                                    controller.toggleDemoPreview(true),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        WearSyncCard(
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondary
                                      .withValues(alpha: 0.14),
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.md),
                                ),
                                child: Icon(
                                  Icons.bedtime_outlined,
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Average Sleep Duration',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      summary.formattedAverageDuration,
                                      style: AppTypography.metricStyle(
                                        context,
                                        fontSize: 28,
                                        color: theme.colorScheme.secondary,
                                      ),
                                    ),
                                    Text(
                                      'Across ${summary.totalNights} recorded nights',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    if (summary.provenance != null) ...[
                                      const SizedBox(height: 4),
                                      DataSourceLabel(
                                        provenance: summary.provenance!,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        WearSyncCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nightly Duration (Hours)',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              WearSyncWeeklyBarChart(
                                unitLabel: 'hrs',
                                points: summary.nights.reversed
                                    .take(7)
                                    .map(
                                      (n) => DailyChartPoint(
                                        dayLabel: DateFormat('E')
                                            .format(n.sleepEndAt.toLocal()),
                                        value: n.durationMinutes / 60.0,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                        if (summary.nights.first.hasStages) ...[
                          const SizedBox(height: AppSpacing.md),
                          _SleepStagesCard(night: summary.nights.first),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          children: [
                            Text(
                              'Sleep History',
                              style: theme.textTheme.titleMedium,
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  _showManualSleepSheet(context, controller),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Log Sleep'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final night in summary.nights) ...[
                          WearSyncCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${DateFormat('MMM d').format(night.sleepStartAt.toLocal())} · ${DateFormat('HH:mm').format(night.sleepStartAt.toLocal())} – ${DateFormat('HH:mm').format(night.sleepEndAt.toLocal())}',
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      DataSourceLabel(
                                        provenance: night.provenance,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  night.formattedDuration,
                                  style: AppTypography.tabularNumbers(
                                    theme.textTheme.titleMedium!,
                                  ),
                                ),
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
      ),
    );
  }
}

class _SleepDisclaimerBanner extends StatelessWidget {
  const _SleepDisclaimerBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: theme.colorScheme.secondary.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoSleepBanner extends StatelessWidget {
  const _DemoSleepBanner({required this.onExitDemo});

  final VoidCallback onExitDemo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.warningLight;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.science_outlined, size: 18, color: accent),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Demo Preview active — sample sleep nights are not real telemetry.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          TextButton(onPressed: onExitDemo, child: const Text('Exit Demo')),
        ],
      ),
    );
  }
}

class _SleepStagesCard extends StatelessWidget {
  const _SleepStagesCard({required this.night});

  final SleepNightRecord night;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final deep = night.deepMinutes ?? 0;
    final light = night.lightMinutes ?? 0;
    final rem = night.remMinutes ?? 0;
    final awake = night.awakeMinutes ?? 0;
    final total = (deep + light + rem + awake).clamp(1, 10000);

    return WearSyncCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Latest Sleep Stages', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  if (deep > 0)
                    Expanded(
                      flex: deep,
                      child: Container(color: AppColors.primary),
                    ),
                  if (light > 0)
                    Expanded(
                      flex: light,
                      child: Container(color: AppColors.secondary),
                    ),
                  if (rem > 0)
                    Expanded(
                      flex: rem,
                      child: Container(color: AppColors.accent),
                    ),
                  if (awake > 0)
                    Expanded(
                      flex: awake,
                      child: Container(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              _StageLegend(
                label: 'Deep',
                minutes: deep,
                total: total,
                color: AppColors.primary,
              ),
              _StageLegend(
                label: 'Light',
                minutes: light,
                total: total,
                color: AppColors.secondary,
              ),
              _StageLegend(
                label: 'REM',
                minutes: rem,
                total: total,
                color: AppColors.accent,
              ),
              _StageLegend(
                label: 'Awake',
                minutes: awake,
                total: total,
                color: theme.colorScheme.outline,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StageLegend extends StatelessWidget {
  const _StageLegend({
    required this.label,
    required this.minutes,
    required this.total,
    required this.color,
  });

  final String label;
  final int minutes;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = ((minutes / total) * 100).round();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ${minutes}m ($pct%)',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

Future<void> _showManualSleepSheet(
  BuildContext context,
  SleepController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ManualSleepSheet(controller: controller),
  );
}

class _ManualSleepSheet extends StatefulWidget {
  const _ManualSleepSheet({required this.controller});

  final SleepController controller;

  @override
  State<_ManualSleepSheet> createState() => _ManualSleepSheetState();
}

class _ManualSleepSheetState extends State<_ManualSleepSheet> {
  final _formKey = GlobalKey<FormState>();
  final _hoursController = TextEditingController(text: '7.5');
  final _deepController = TextEditingController();
  final _remController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _hoursController.dispose();
    _deepController.dispose();
    _remController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final hours = double.parse(_hoursController.text.trim());
      final totalMinutes = (hours * 60).round();
      final endAt = DateTime.now().toUtc();
      final startAt = endAt.subtract(Duration(minutes: totalMinutes));

      final deep = int.tryParse(_deepController.text.trim());
      final rem = int.tryParse(_remController.text.trim());

      final syncedOnline = await widget.controller.logManualSleep(
        CreateManualSleepInput(
          sleepStartAt: startAt,
          sleepEndAt: endAt,
          deepMinutes: deep,
          remMinutes: rem,
        ),
      );

      if (mounted) {
        Navigator.of(context).pop();
        WearSyncFeedback.showSuccess(
          context,
          syncedOnline
              ? 'Manual sleep log saved.'
              : 'Offline mode: sleep log queued for sync.',
        );
      }
    } catch (e) {
      if (mounted) {
        WearSyncFeedback.showError(
          context,
          e is AppFailure ? e.message : 'Unable to save sleep record.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Log Sleep Session', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Tagged automatically as Manual Entry. Informational tracking only.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              WearSyncTextField(
                label: 'Duration (hours)',
                controller: _hoursController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                prefixIcon: Icons.bedtime_outlined,
                validator: (val) {
                  final parsed = double.tryParse((val ?? '').trim());
                  if (parsed == null || parsed <= 0 || parsed > 24) {
                    return 'Enter sleep duration between 0.1 and 24 hours';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: WearSyncTextField(
                      label: 'Deep (min, opt.)',
                      controller: _deepController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: WearSyncTextField(
                      label: 'REM (min, opt.)',
                      controller: _remController,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              WearSyncButton(
                label: 'Save Sleep Session',
                isLoading: _saving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
