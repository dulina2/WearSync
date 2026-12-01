import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_sync_queue.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import '../data/activity_repository.dart';
import '../domain/activity_models.dart';

final activityRepositoryProvider = Provider<ActivityRepository>((ref) {
  return RemoteActivityRepository(ref.watch(apiClientProvider));
});

class ActivityHistoryState {
  const ActivityHistoryState({
    required this.records,
    required this.workouts,
    required this.pagination,
    this.range = ActivityDateRangeFilter.last30Days,
    this.sourceFilter,
    this.isLoadingMore = false,
  });

  final List<ActivityRecordItem> records;
  final List<WorkoutRecordItem> workouts;
  final ActivityPagination pagination;
  final ActivityDateRangeFilter range;
  final DataProvenance? sourceFilter;
  final bool isLoadingMore;

  ActivityHistoryState copyWith({
    List<ActivityRecordItem>? records,
    List<WorkoutRecordItem>? workouts,
    ActivityPagination? pagination,
    ActivityDateRangeFilter? range,
    DataProvenance? sourceFilter,
    bool clearSourceFilter = false,
    bool? isLoadingMore,
  }) {
    return ActivityHistoryState(
      records: records ?? this.records,
      workouts: workouts ?? this.workouts,
      pagination: pagination ?? this.pagination,
      range: range ?? this.range,
      sourceFilter:
          clearSourceFilter ? null : (sourceFilter ?? this.sourceFilter),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class ActivityHistoryController extends AsyncNotifier<ActivityHistoryState> {
  ActivityDateRangeFilter _range = ActivityDateRangeFilter.last30Days;
  DataProvenance? _sourceFilter;

  @override
  Future<ActivityHistoryState> build() async {
    return _loadPage(1);
  }

  Future<ActivityHistoryState> _loadPage(int page) async {
    final result = await ref.read(activityRepositoryProvider).fetchHistory(
          page: page,
          limit: 20,
          range: _range,
          sourceFilter: _sourceFilter,
        );

    return ActivityHistoryState(
      records: result.records,
      workouts: result.workouts,
      pagination: result.pagination,
      range: _range,
      sourceFilter: _sourceFilter,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _loadPage(1));
  }

  Future<void> setFilters({
    ActivityDateRangeFilter? range,
    DataProvenance? sourceFilter,
    bool clearSourceFilter = false,
  }) async {
    if (range != null) _range = range;
    if (clearSourceFilter) {
      _sourceFilter = null;
    } else if (sourceFilter != null) {
      _sourceFilter = sourceFilter;
    }
    await refresh();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.pagination.hasMore) {
      return;
    }

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final nextPage = await ref.read(activityRepositoryProvider).fetchHistory(
            page: current.pagination.page + 1,
            limit: current.pagination.limit,
            range: _range,
            sourceFilter: _sourceFilter,
          );
      state = AsyncData(
        current.copyWith(
          records: [...current.records, ...nextPage.records],
          pagination: nextPage.pagination,
          isLoadingMore: false,
        ),
      );
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<ActivityRecordItem> logManualActivity(
    CreateManualActivityInput input,
  ) async {
    try {
      final created =
          await ref.read(activityRepositoryProvider).createManualActivity(input);
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(
          current.copyWith(
            records: [created, ...current.records],
            pagination: ActivityPagination(
              page: current.pagination.page,
              limit: current.pagination.limit,
              total: current.pagination.total + 1,
              totalPages: current.pagination.totalPages,
            ),
          ),
        );
      }
      ref.invalidate(dashboardControllerProvider);
      return created;
    } on NetworkFailure {
      final queued = await ref
          .read(offlineSyncQueueProvider.notifier)
          .enqueueManualActivity(input);
      final optimistic = ActivityRecordItem(
        id: 'queued-${queued.id}',
        steps: input.steps,
        distanceMeters: input.distanceMeters,
        activeMinutes: input.activeMinutes,
        caloriesKcal: input.caloriesKcal,
        provenance: DataProvenance.manual,
        recordedStartAt: input.recordedStartAt,
        recordedEndAt: input.recordedEndAt,
      );
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(
          current.copyWith(
            records: [optimistic, ...current.records],
            pagination: ActivityPagination(
              page: current.pagination.page,
              limit: current.pagination.limit,
              total: current.pagination.total + 1,
              totalPages: current.pagination.totalPages,
            ),
          ),
        );
      }
      return optimistic;
    }
  }

  Future<WorkoutRecordItem> logManualWorkout(
    CreateManualWorkoutInput input,
  ) async {
    try {
      final created =
          await ref.read(activityRepositoryProvider).createManualWorkout(input);
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(
          current.copyWith(workouts: [created, ...current.workouts]),
        );
      }
      return created;
    } on NetworkFailure {
      final queued = await ref
          .read(offlineSyncQueueProvider.notifier)
          .enqueueManualWorkout(input);
      final optimistic = WorkoutRecordItem(
        id: 'queued-${queued.id}',
        workoutType: input.workoutType,
        durationMinutes: input.durationMinutes,
        distanceMeters: input.distanceMeters,
        caloriesKcal: input.caloriesKcal,
        avgHeartRate: input.avgHeartRate,
        provenance: DataProvenance.manual,
        startedAt: input.startedAt,
        endedAt: input.endedAt,
      );
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(
          current.copyWith(workouts: [optimistic, ...current.workouts]),
        );
      }
      return optimistic;
    }
  }

  Future<void> deleteRecord(String id) async {
    if (id.startsWith('queued-')) {
      final opId = id.substring('queued-'.length);
      await ref.read(offlineSyncQueueProvider.notifier).removeOperation(opId);
    } else {
      await ref.read(activityRepositoryProvider).deleteActivityRecord(id);
    }
    final current = state.valueOrNull;
    if (current != null) {
      final remaining = current.records.where((r) => r.id != id).toList();
      final nextTotal =
          current.pagination.total > 0 ? current.pagination.total - 1 : 0;
      state = AsyncData(
        current.copyWith(
          records: remaining,
          pagination: ActivityPagination(
            page: current.pagination.page,
            limit: current.pagination.limit,
            total: nextTotal,
            totalPages: current.pagination.totalPages,
          ),
        ),
      );
    }
    ref.invalidate(dashboardControllerProvider);
  }
}

final activityHistoryControllerProvider =
    AsyncNotifierProvider<ActivityHistoryController, ActivityHistoryState>(
  ActivityHistoryController.new,
);

final activityDetailProvider =
    FutureProvider.autoDispose.family<ActivityRecordItem, String>((ref, id) async {
  if (id.startsWith('queued-')) {
    final loaded = ref.read(activityHistoryControllerProvider).valueOrNull;
    if (loaded != null) {
      for (final item in loaded.records) {
        if (item.id == id) return item;
      }
    }
  }
  return ref.watch(activityRepositoryProvider).getRecordDetail(id);
});
