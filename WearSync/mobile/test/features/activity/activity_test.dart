import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/errors/app_failure.dart';
import 'package:wearsync/core/offline/offline_sync_queue.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/activity/data/activity_repository.dart';
import 'package:wearsync/features/activity/domain/activity_models.dart';
import 'package:wearsync/features/activity/presentation/activity_controller.dart';
import 'package:wearsync/features/activity/presentation/activity_detail_screen.dart';
import 'package:wearsync/features/activity/presentation/activity_history_screen.dart';
import 'package:wearsync/features/activity/presentation/activity_screen.dart';

class _FakeActivityRepository implements ActivityRepository {
  _FakeActivityRepository({
    List<ActivityRecordItem>? initialRecords,
    List<WorkoutRecordItem>? initialWorkouts,
    this.failManualWriteOffline = false,
  })  : records = initialRecords ?? [],
        workouts = initialWorkouts ?? [];

  final List<ActivityRecordItem> records;
  final List<WorkoutRecordItem> workouts;
  final bool failManualWriteOffline;

  @override
  Future<ActivityRecordItem> createManualActivity(
    CreateManualActivityInput input,
  ) async {
    if (failManualWriteOffline) {
      throw const NetworkFailure('Offline');
    }
    final created = ActivityRecordItem(
      id: 'act-new',
      steps: input.steps,
      distanceMeters: input.distanceMeters,
      activeMinutes: input.activeMinutes,
      caloriesKcal: input.caloriesKcal,
      provenance: DataProvenance.manual,
      recordedStartAt: input.recordedStartAt,
      recordedEndAt: input.recordedEndAt,
    );
    records.insert(0, created);
    return created;
  }

  @override
  Future<WorkoutRecordItem> createManualWorkout(
    CreateManualWorkoutInput input,
  ) async {
    final created = WorkoutRecordItem(
      id: 'wk-new',
      workoutType: input.workoutType,
      durationMinutes: input.durationMinutes,
      distanceMeters: input.distanceMeters,
      avgHeartRate: input.avgHeartRate,
      provenance: DataProvenance.manual,
      startedAt: input.startedAt,
      endedAt: input.endedAt,
    );
    workouts.insert(0, created);
    return created;
  }

  @override
  Future<void> deleteActivityRecord(String id) async {
    records.removeWhere((r) => r.id == id);
  }

  @override
  Future<ActivityHistoryPage> fetchHistory({
    int page = 1,
    int limit = 20,
    ActivityDateRangeFilter range = ActivityDateRangeFilter.last30Days,
    DataProvenance? sourceFilter,
  }) async {
    final filtered = sourceFilter == null
        ? records
        : records.where((r) => r.provenance == sourceFilter).toList();
    return ActivityHistoryPage(
      records: filtered,
      workouts: workouts,
      pagination: ActivityPagination(
        page: page,
        limit: limit,
        total: filtered.length,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<ActivityRecordItem> getRecordDetail(String id) async {
    return records.firstWhere((r) => r.id == id);
  }
}

void main() {
  group('Phase 15 Activity Tracking & History UI', () {
    testWidgets('displays workouts and activity records with provenance labels',
        (tester) async {
      final repo = _FakeActivityRepository(
        initialRecords: [
          ActivityRecordItem(
            id: 'a1',
            steps: 4250,
            distanceMeters: 3180,
            activeMinutes: 35,
            provenance: DataProvenance.healthConnect,
            recordedStartAt: DateTime.utc(2026, 12, 1, 8, 0),
            recordedEndAt: DateTime.utc(2026, 12, 1, 8, 35),
          ),
        ],
        initialWorkouts: [
          WorkoutRecordItem(
            id: 'w1',
            workoutType: 'Morning Run',
            durationMinutes: 32,
            provenance: DataProvenance.bleGatt,
            startedAt: DateTime.utc(2026, 12, 1, 7, 0),
            endedAt: DateTime.utc(2026, 12, 1, 7, 32),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [activityRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ActivityScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Morning Run'), findsOneWidget);
      expect(find.text('4,250 steps'), findsOneWidget);
      expect(find.textContaining('Health Connect'), findsOneWidget);
      expect(find.textContaining('Bluetooth LE'), findsOneWidget);
    });

    testWidgets('logs manual activity from bottom sheet and updates list',
        (tester) async {
      final repo = _FakeActivityRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [activityRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ActivityScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log Activity').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Activity Entry'));
      await tester.pumpAndSettle();

      expect(find.text('2,500 steps'), findsOneWidget);
      expect(find.textContaining('Manual Entry'), findsOneWidget);
    });

    testWidgets('ActivityHistoryScreen renders total count and filter dropdown',
        (tester) async {
      final repo = _FakeActivityRepository(
        initialRecords: [
          ActivityRecordItem(
            id: 'a1',
            steps: 1800,
            distanceMeters: 1350,
            activeMinutes: 16,
            provenance: DataProvenance.manual,
            recordedStartAt: DateTime.utc(2026, 12, 1, 9, 0),
            recordedEndAt: DateTime.utc(2026, 12, 1, 9, 16),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [activityRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ActivityHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 record found'), findsOneWidget);
      expect(find.text('1,800 steps'), findsOneWidget);
    });

    testWidgets('ActivityDetailScreen renders full record metrics and delete CTA',
        (tester) async {
      final repo = _FakeActivityRepository(
        initialRecords: [
          ActivityRecordItem(
            id: 'a-detail',
            steps: 5200,
            distanceMeters: 3900,
            activeMinutes: 42,
            caloriesKcal: 265,
            provenance: DataProvenance.manual,
            recordedStartAt: DateTime.utc(2026, 12, 1, 9, 0),
            recordedEndAt: DateTime.utc(2026, 12, 1, 9, 42),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [activityRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ActivityDetailScreen(activityId: 'a-detail'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5,200 steps'), findsOneWidget);
      expect(find.text('3.90 km'), findsOneWidget);
      expect(find.text('42 min'), findsOneWidget);
      expect(find.text('265 kcal'), findsOneWidget);
      expect(find.text('Delete Activity Entry'), findsOneWidget);
    });

    test('ActivityHistoryController updates pagination total and removes queued ops',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = _FakeActivityRepository(failManualWriteOffline: true);
      final container = ProviderContainer(
        overrides: [activityRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final initial =
          await container.read(activityHistoryControllerProvider.future);
      expect(initial.pagination.total, 0);

      final created = await container
          .read(activityHistoryControllerProvider.notifier)
          .logManualActivity(
            CreateManualActivityInput(
              steps: 1200,
              distanceMeters: 900,
              activeMinutes: 12,
              recordedStartAt: DateTime.utc(2026, 12, 1, 8, 0),
              recordedEndAt: DateTime.utc(2026, 12, 1, 8, 12),
            ),
          );

      expect(created.id.startsWith('queued-'), isTrue);
      expect(
        container.read(activityHistoryControllerProvider).value!.pagination.total,
        1,
      );
      expect(container.read(offlineSyncQueueProvider).value!.pendingCount, 1);

      await container
          .read(activityHistoryControllerProvider.notifier)
          .deleteRecord(created.id);

      expect(
        container.read(activityHistoryControllerProvider).value!.pagination.total,
        0,
      );
      expect(container.read(offlineSyncQueueProvider).value!.pendingCount, 0);
    });
  });
}
