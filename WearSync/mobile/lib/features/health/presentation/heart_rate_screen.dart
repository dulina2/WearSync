import 'package:fl_chart/fl_chart.dart';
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

/// Phase 16 Heart-Rate Trends & Manual Logging Screen.
/// Always presents non-medical informational disclaimer and strict data provenance.
class HeartRateScreen extends ConsumerWidget {
  const HeartRateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hrAsync = ref.watch(heartRateControllerProvider);
    final controller = ref.read(heartRateControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Heart Rate'),
        actions: [
          IconButton(
            tooltip: 'Log BPM',
            onPressed: () => _showManualHeartRateSheet(context, controller),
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
              _HealthDisclaimerBanner(
                text: hrAsync.valueOrNull?.summary.disclaimer ??
                    AppConstants.healthDisclaimer,
              ),
              const SizedBox(height: AppSpacing.md),
              hrAsync.when(
                loading: () => Column(
                  children: const [
                    WearSyncSkeleton(height: 44),
                    SizedBox(height: AppSpacing.md),
                    WearSyncSkeleton(height: 140),
                    SizedBox(height: AppSpacing.md),
                    WearSyncSkeleton(height: 200),
                  ],
                ),
                error: (err, _) => Column(
                  children: [
                    WearSyncErrorView(
                      title: 'Unable to Load Heart Rate',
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
                        _DemoHealthBanner(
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
                          icon: Icons.favorite_outline,
                          title: 'No Heart-Rate Readings Yet',
                          message:
                              'Sync a supported BLE strap, Health Connect, or log a manual reading for your records.',
                          actionLabel: 'Log BPM Manually',
                          onAction: () =>
                              _showManualHeartRateSheet(context, controller),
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final crossAxisCount =
                                constraints.maxWidth >= 600 ? 4 : 2;
                            final tileHeight = MediaQuery.textScalerOf(context)
                                .scale(94)
                                .clamp(92.0, 148.0);
                            return GridView(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: AppSpacing.sm,
                                crossAxisSpacing: AppSpacing.sm,
                                mainAxisExtent: tileHeight,
                              ),
                              children: [
                                _BpmStatCard(
                                  label: 'Latest Reading',
                                  value: summary.latestBpm != null
                                      ? '${summary.latestBpm} BPM'
                                      : '--',
                                  accentColor: theme.colorScheme.error,
                                ),
                                _BpmStatCard(
                                  label: 'Resting Avg',
                                  value: summary.restingAvgBpm != null
                                      ? '${summary.restingAvgBpm} BPM'
                                      : '--',
                                  accentColor: theme.colorScheme.secondary,
                                ),
                                _BpmStatCard(
                                  label: '${viewState.days}-Day Avg',
                                  value: summary.avgBpm != null
                                      ? '${summary.avgBpm} BPM'
                                      : '--',
                                  accentColor: theme.colorScheme.primary,
                                ),
                                _BpmStatCard(
                                  label: 'Min / Max',
                                  value: summary.minBpm != null &&
                                          summary.maxBpm != null
                                      ? '${summary.minBpm}–${summary.maxBpm}'
                                      : '--',
                                  accentColor: theme.colorScheme.onSurface,
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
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
                                    'Heart-Rate Trend',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (summary.provenance != null)
                                    DataSourceLabel(
                                      provenance: summary.provenance!,
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              _HeartRateLineChart(records: summary.records),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          children: [
                            Text(
                              'Recent Readings',
                              style: theme.textTheme.titleMedium,
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  _showManualHeartRateSheet(context, controller),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Log BPM'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final item in summary.records.take(20)) ...[
                          WearSyncCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error
                                        .withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(AppRadii.md),
                                  ),
                                  child: Icon(
                                    Icons.favorite_outline,
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${item.bpm} BPM · ${item.context.displayLabel}',
                                        style: AppTypography.tabularNumbers(
                                          theme.textTheme.titleSmall!,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      DataSourceLabel(
                                        provenance: item.provenance,
                                        syncedAtLabel: DateFormat('MMM d, HH:mm')
                                            .format(item.measuredAt.toLocal()),
                                      ),
                                    ],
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

class _HealthDisclaimerBanner extends StatelessWidget {
  const _HealthDisclaimerBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: theme.colorScheme.primary),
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

class _DemoHealthBanner extends StatelessWidget {
  const _DemoHealthBanner({required this.onExitDemo});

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
              'Demo Preview active — sample values are not real sensor readings.',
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

class _BpmStatCard extends StatelessWidget {
  const _BpmStatCard({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.metricStyle(
              context,
              fontSize: 20,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeartRateLineChart extends StatelessWidget {
  const _HeartRateLineChart({required this.records});

  final List<HeartRateSampleItem> records;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ordered = records.reversed.toList();
    final spots = List.generate(
      ordered.length,
      (index) => FlSpot(index.toDouble(), ordered[index].bpm.toDouble()),
    );

    final minVal = ordered
        .map((e) => e.bpm.toDouble())
        .reduce((a, b) => a < b ? a : b);
    final maxVal = ordered
        .map((e) => e.bpm.toDouble())
        .reduce((a, b) => a > b ? a : b);

    return SizedBox(
      height: 180,
      child: LineChart(
        LineChartData(
          minY: (minVal - 10).clamp(25, 220),
          maxY: (maxVal + 10).clamp(60, 250),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: 20,
                getTitlesWidget: (val, _) => Text(
                  val.toInt().toString(),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: ordered.length > 2,
              color: theme.colorScheme.error,
              barWidth: 3,
              dotData: FlDotData(show: ordered.length <= 15),
              belowBarData: BarAreaData(
                show: true,
                color: theme.colorScheme.error.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showManualHeartRateSheet(
  BuildContext context,
  HeartRateController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ManualHeartRateSheet(controller: controller),
  );
}

class _ManualHeartRateSheet extends StatefulWidget {
  const _ManualHeartRateSheet({required this.controller});

  final HeartRateController controller;

  @override
  State<_ManualHeartRateSheet> createState() => _ManualHeartRateSheetState();
}

class _ManualHeartRateSheetState extends State<_ManualHeartRateSheet> {
  final _formKey = GlobalKey<FormState>();
  final _bpmController = TextEditingController(text: '68');
  HeartRateMeasurementContext _context = HeartRateMeasurementContext.resting;
  bool _saving = false;

  @override
  void dispose() {
    _bpmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final bpm = int.parse(_bpmController.text.trim());
      final syncedOnline = await widget.controller.logManualHeartRate(
        CreateManualHeartRateInput(
          bpm: bpm,
          context: _context,
          measuredAt: DateTime.now().toUtc(),
        ),
      );
      if (mounted) {
        Navigator.of(context).pop();
        WearSyncFeedback.showSuccess(
          context,
          syncedOnline
              ? 'Manual heart-rate reading saved.'
              : 'Offline mode: heart-rate reading queued for sync.',
        );
      }
    } catch (e) {
      if (mounted) {
        WearSyncFeedback.showError(
          context,
          e is AppFailure ? e.message : 'Unable to save heart-rate entry.',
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
              Text('Log Heart Rate', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'Tagged automatically as Manual Entry. Informational tracking only.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              WearSyncTextField(
                label: 'Heart Rate (BPM)',
                controller: _bpmController,
                keyboardType: TextInputType.number,
                prefixIcon: Icons.favorite_outline,
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null || parsed < 25 || parsed > 250) {
                    return 'Enter a value between 25 and 250 BPM';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Context', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                children: HeartRateMeasurementContext.values.map((ctx) {
                  final selected = _context == ctx;
                  return ChoiceChip(
                    label: Text(ctx.displayLabel),
                    selected: selected,
                    onSelected: (_) => setState(() => _context = ctx),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              WearSyncButton(
                label: 'Save Heart-Rate Reading',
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
