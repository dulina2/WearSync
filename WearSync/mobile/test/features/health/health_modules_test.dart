import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/health/data/health_repository.dart';
import 'package:wearsync/features/health/domain/health_models.dart';
import 'package:wearsync/features/health/presentation/health_controller.dart';
import 'package:wearsync/features/health/presentation/heart_rate_screen.dart';
import 'package:wearsync/features/health/presentation/sleep_screen.dart';

class _FakeHealthMetricsRepository implements HealthMetricsRepository {
  _FakeHealthMetricsRepository({
    HeartRateTrendSummary? hrSummary,
    SleepTrendSummary? sleepSummary,
  })  : _hrSummary = hrSummary ??
            const HeartRateTrendSummary(
              days: 7,
              latestBpm: null,
              minBpm: null,
              maxBpm: null,
              avgBpm: null,
              restingAvgBpm: null,
              provenance: null,
              isDemo: false,
              disclaimer: AppConstants.healthDisclaimer,
              records: [],
            ),
        _sleepSummary = sleepSummary ??
            const SleepTrendSummary(
              days: 7,
              totalNights: 0,
              avgDurationMinutes: 0,
              provenance: null,
              isDemo: false,
              disclaimer: AppConstants.healthDisclaimer,
              nights: [],
            );

  HeartRateTrendSummary _hrSummary;
  SleepTrendSummary _sleepSummary;

  @override
  Future<HeartRateSampleItem> createManualHeartRate(
    CreateManualHeartRateInput input,
  ) async {
    final created = HeartRateSampleItem(
      id: 'hr-manual-1',
      bpm: input.bpm,
      context: input.context,
      provenance: DataProvenance.manual,
      measuredAt: input.measuredAt,
    );
    final updatedRecords = [created, ..._hrSummary.records];
    _hrSummary = HeartRateTrendSummary(
      days: _hrSummary.days,
      latestBpm: created.bpm,
      minBpm: created.bpm,
      maxBpm: created.bpm,
      avgBpm: created.bpm,
      restingAvgBpm:
          created.context == HeartRateMeasurementContext.resting
              ? created.bpm
              : null,
      provenance: DataProvenance.manual,
      isDemo: false,
      disclaimer: AppConstants.healthDisclaimer,
      records: updatedRecords,
    );
    return created;
  }

  @override
  Future<SleepNightRecord> createManualSleep(
    CreateManualSleepInput input,
  ) async {
    final minutes =
        input.sleepEndAt.difference(input.sleepStartAt).inMinutes.clamp(1, 1440);
    final created = SleepNightRecord(
      id: 'slp-manual-1',
      sleepStartAt: input.sleepStartAt,
      sleepEndAt: input.sleepEndAt,
      durationMinutes: minutes,
      deepMinutes: input.deepMinutes,
      remMinutes: input.remMinutes,
      provenance: DataProvenance.manual,
    );
    final nights = [created, ..._sleepSummary.nights];
    _sleepSummary = SleepTrendSummary(
      days: _sleepSummary.days,
      totalNights: nights.length,
      avgDurationMinutes: minutes,
      provenance: DataProvenance.manual,
      isDemo: false,
      disclaimer: AppConstants.healthDisclaimer,
      nights: nights,
    );
    return created;
  }

  @override
  Future<HeartRateTrendSummary> fetchHeartRateSummary({int days = 7}) async {
    return _hrSummary;
  }

  @override
  Future<SleepTrendSummary> fetchSleepSummary({int days = 7}) async {
    return _sleepSummary;
  }
}

void main() {
  group('Phase 16 Heart-Rate & Sleep Modules UI', () {
    testWidgets(
      'HeartRateScreen shows non-medical disclaimer, empty actions, and Demo Preview toggle',
      (tester) async {
        final repo = _FakeHealthMetricsRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [healthMetricsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const HeartRateScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppConstants.healthDisclaimer), findsOneWidget);
        expect(find.text('No Heart-Rate Readings Yet'), findsOneWidget);

        await tester.tap(find.text('View Demo Preview'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Demo Preview active'), findsOneWidget);
        expect(find.text('68 BPM'), findsOneWidget);
        expect(find.textContaining('Demo Data'), findsWidgets);
      },
    );

    testWidgets(
      'HeartRateScreen submits manual BPM reading with Manual Entry provenance',
      (tester) async {
        final repo = _FakeHealthMetricsRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [healthMetricsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const HeartRateScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Log BPM Manually'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Heart-Rate Reading'));
        await tester.pumpAndSettle();

        expect(find.text('68 BPM'), findsOneWidget);
        expect(find.textContaining('Manual Entry'), findsWidgets);
      },
    );

    testWidgets(
      'SleepScreen displays disclaimer, average duration, and sleep stage breakdown',
      (tester) async {
        final repo = _FakeHealthMetricsRepository(
          sleepSummary: SleepTrendSummary(
            days: 7,
            totalNights: 1,
            avgDurationMinutes: 450,
            provenance: DataProvenance.healthConnect,
            isDemo: false,
            disclaimer: AppConstants.healthDisclaimer,
            nights: [
              SleepNightRecord(
                id: 's1',
                sleepStartAt: DateTime.utc(2026, 11, 30, 23, 0),
                sleepEndAt: DateTime.utc(2026, 12, 1, 6, 30),
                durationMinutes: 450,
                deepMinutes: 90,
                lightMinutes: 240,
                remMinutes: 100,
                awakeMinutes: 20,
                provenance: DataProvenance.healthConnect,
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [healthMetricsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const SleepScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppConstants.healthDisclaimer), findsOneWidget);
        expect(find.text('7h 30m'), findsWidgets);
        expect(find.text('Latest Sleep Stages'), findsOneWidget);
        expect(find.textContaining('Deep 90m'), findsOneWidget);
        expect(find.textContaining('Health Connect'), findsWidgets);
      },
    );
  });
}
