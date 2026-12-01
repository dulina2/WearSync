import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_sync_queue.dart';
import '../data/health_repository.dart';
import '../domain/health_models.dart';

final healthMetricsRepositoryProvider = Provider<HealthMetricsRepository>((ref) {
  return RemoteHealthMetricsRepository(ref.watch(apiClientProvider));
});

class HealthMetricsViewState<T> {
  const HealthMetricsViewState({
    required this.days,
    required this.showDemoPreview,
    required this.summary,
  });

  final int days;
  final bool showDemoPreview;
  final T summary;

  HealthMetricsViewState<T> copyWith({
    int? days,
    bool? showDemoPreview,
    T? summary,
  }) {
    return HealthMetricsViewState<T>(
      days: days ?? this.days,
      showDemoPreview: showDemoPreview ?? this.showDemoPreview,
      summary: summary ?? this.summary,
    );
  }
}

class HeartRateController
    extends AsyncNotifier<HealthMetricsViewState<HeartRateTrendSummary>> {
  int _days = 7;
  bool _showDemoPreview = false;

  @override
  Future<HealthMetricsViewState<HeartRateTrendSummary>> build() {
    return _load();
  }

  Future<HealthMetricsViewState<HeartRateTrendSummary>> _load() async {
    if (_showDemoPreview) {
      return HealthMetricsViewState(
        days: _days,
        showDemoPreview: true,
        summary: HeartRateTrendSummary.demoSample(_days),
      );
    }
    final summary = await ref
        .read(healthMetricsRepositoryProvider)
        .fetchHeartRateSummary(days: _days);
    return HealthMetricsViewState(
      days: _days,
      showDemoPreview: false,
      summary: summary,
    );
  }

  Future<void> selectDays(int days) async {
    _days = days;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> toggleDemoPreview(bool enabled) async {
    _showDemoPreview = enabled;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// Returns true when synced immediately online, or false when queued offline.
  Future<bool> logManualHeartRate(CreateManualHeartRateInput input) async {
    try {
      await ref
          .read(healthMetricsRepositoryProvider)
          .createManualHeartRate(input);
      _showDemoPreview = false;
      state = await AsyncValue.guard(_load);
      return true;
    } on NetworkFailure {
      final queued = await ref
          .read(offlineSyncQueueProvider.notifier)
          .enqueueManualHeartRate(input);
      final current = state.valueOrNull;
      if (current != null) {
        final optimistic = HeartRateSampleItem(
          id: 'queued-${queued.id}',
          bpm: input.bpm,
          context: input.context,
          provenance: DataProvenance.manual,
          measuredAt: input.measuredAt,
        );
        final updatedRecords = [optimistic, ...current.summary.records];
        final bpms = updatedRecords.map((r) => r.bpm).toList();
        state = AsyncData(
          current.copyWith(
            showDemoPreview: false,
            summary: HeartRateTrendSummary(
              days: current.summary.days,
              latestBpm: input.bpm,
              minBpm: bpms.reduce((a, b) => a < b ? a : b),
              maxBpm: bpms.reduce((a, b) => a > b ? a : b),
              avgBpm: (bpms.reduce((a, b) => a + b) / bpms.length).round(),
              restingAvgBpm: current.summary.restingAvgBpm,
              provenance:
                  current.summary.provenance ?? DataProvenance.manual,
              isDemo: false,
              disclaimer: current.summary.disclaimer,
              records: updatedRecords,
              isCachedOffline: true,
            ),
          ),
        );
      }
      return false;
    }
  }
}

final heartRateControllerProvider = AsyncNotifierProvider<HeartRateController,
    HealthMetricsViewState<HeartRateTrendSummary>>(HeartRateController.new);

class SleepController
    extends AsyncNotifier<HealthMetricsViewState<SleepTrendSummary>> {
  int _days = 7;
  bool _showDemoPreview = false;

  @override
  Future<HealthMetricsViewState<SleepTrendSummary>> build() {
    return _load();
  }

  Future<HealthMetricsViewState<SleepTrendSummary>> _load() async {
    if (_showDemoPreview) {
      return HealthMetricsViewState(
        days: _days,
        showDemoPreview: true,
        summary: SleepTrendSummary.demoSample(_days),
      );
    }
    final summary = await ref
        .read(healthMetricsRepositoryProvider)
        .fetchSleepSummary(days: _days);
    return HealthMetricsViewState(
      days: _days,
      showDemoPreview: false,
      summary: summary,
    );
  }

  Future<void> selectDays(int days) async {
    _days = days;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> toggleDemoPreview(bool enabled) async {
    _showDemoPreview = enabled;
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  /// Returns true when synced immediately online, or false when queued offline.
  Future<bool> logManualSleep(CreateManualSleepInput input) async {
    try {
      await ref.read(healthMetricsRepositoryProvider).createManualSleep(input);
      _showDemoPreview = false;
      state = await AsyncValue.guard(_load);
      return true;
    } on NetworkFailure {
      final queued = await ref
          .read(offlineSyncQueueProvider.notifier)
          .enqueueManualSleep(input);
      final current = state.valueOrNull;
      if (current != null) {
        final durationMinutes =
            input.sleepEndAt.difference(input.sleepStartAt).inMinutes.clamp(1, 1440);
        final optimistic = SleepNightRecord(
          id: 'queued-${queued.id}',
          sleepStartAt: input.sleepStartAt,
          sleepEndAt: input.sleepEndAt,
          durationMinutes: durationMinutes,
          deepMinutes: input.deepMinutes,
          lightMinutes: input.lightMinutes,
          remMinutes: input.remMinutes,
          awakeMinutes: input.awakeMinutes,
          provenance: DataProvenance.manual,
        );
        final nights = [optimistic, ...current.summary.nights];
        final avgMinutes =
            (nights.map((n) => n.durationMinutes).reduce((a, b) => a + b) /
                    nights.length)
                .round();
        state = AsyncData(
          current.copyWith(
            showDemoPreview: false,
            summary: SleepTrendSummary(
              days: current.summary.days,
              totalNights: nights.length,
              avgDurationMinutes: avgMinutes,
              provenance:
                  current.summary.provenance ?? DataProvenance.manual,
              isDemo: false,
              disclaimer: current.summary.disclaimer,
              nights: nights,
              isCachedOffline: true,
            ),
          ),
        );
      }
      return false;
    }
  }
}

final sleepControllerProvider = AsyncNotifierProvider<SleepController,
    HealthMetricsViewState<SleepTrendSummary>>(SleepController.new);
