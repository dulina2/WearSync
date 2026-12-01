import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_cache_store.dart';
import '../domain/activity_models.dart';

abstract interface class ActivityRepository {
  Future<ActivityHistoryPage> fetchHistory({
    int page = 1,
    int limit = 20,
    ActivityDateRangeFilter range = ActivityDateRangeFilter.last30Days,
    DataProvenance? sourceFilter,
  });

  Future<ActivityRecordItem> getRecordDetail(String id);

  Future<ActivityRecordItem> createManualActivity(
    CreateManualActivityInput input,
  );

  Future<WorkoutRecordItem> createManualWorkout(
    CreateManualWorkoutInput input,
  );

  Future<void> deleteActivityRecord(String id);
}

class RemoteActivityRepository implements ActivityRepository {
  RemoteActivityRepository(
    this._dio, {
    OfflineCacheStore? cacheStore,
  }) : _cacheStore = cacheStore ?? OfflineCacheStore();

  final Dio _dio;
  final OfflineCacheStore _cacheStore;

  String _cacheKey(ActivityDateRangeFilter range) =>
      'wearsync_cached_activity_history_${range.name}_v1';

  String? _toApiSource(DataProvenance? provenance) {
    return switch (provenance) {
      DataProvenance.bleGatt => 'BLE_GATT',
      DataProvenance.healthConnect => 'HEALTH_CONNECT',
      DataProvenance.healthKit => 'HEALTHKIT',
      DataProvenance.manufacturerSdk => 'MANUFACTURER_SDK',
      DataProvenance.manual => 'MANUAL',
      DataProvenance.demo => 'DEMO',
      null => null,
    };
  }

  ActivityHistoryPage _parseHistoryBody(
    Map<String, dynamic> body, {
    bool isCachedOffline = false,
  }) {
    final rawRecords = body['records'] as List<dynamic>? ?? const [];
    final rawWorkouts = body['workouts'] as List<dynamic>? ?? const [];
    final rawPagination =
        body['pagination'] as Map<String, dynamic>? ?? <String, dynamic>{};

    return ActivityHistoryPage(
      records: rawRecords
          .whereType<Map<String, dynamic>>()
          .map(ActivityRecordItem.fromJson)
          .toList(),
      workouts: rawWorkouts
          .whereType<Map<String, dynamic>>()
          .map(WorkoutRecordItem.fromJson)
          .toList(),
      pagination: ActivityPagination.fromJson(rawPagination),
      isCachedOffline: isCachedOffline,
    );
  }

  @override
  Future<ActivityHistoryPage> fetchHistory({
    int page = 1,
    int limit = 20,
    ActivityDateRangeFilter range = ActivityDateRangeFilter.last30Days,
    DataProvenance? sourceFilter,
  }) async {
    final now = DateTime.now().toUtc();
    final fmt = DateFormat('yyyy-MM-dd');
    final String? startDate = switch (range) {
      ActivityDateRangeFilter.last7Days =>
        fmt.format(now.subtract(const Duration(days: 6))),
      ActivityDateRangeFilter.last30Days =>
        fmt.format(now.subtract(const Duration(days: 29))),
      ActivityDateRangeFilter.allTime => null,
    };

    final apiSource = _toApiSource(sourceFilter);

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/activity/history',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (startDate != null) 'startDate': startDate,
          if (apiSource != null) 'dataSource': apiSource,
        },
      );
      final body = response.data ?? <String, dynamic>{};
      if (page == 1 && sourceFilter == null) {
        await _cacheStore.writeJson(_cacheKey(range), body);
      }
      return _parseHistoryBody(body);
    } on DioException catch (e) {
      if (page == 1 && sourceFilter == null && isTransientNetworkError(e)) {
        final cached = await _cacheStore.readJson(_cacheKey(range));
        if (cached != null) {
          return _parseHistoryBody(cached.payload, isCachedOffline: true);
        }
      }
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load activity history.');
    }
  }

  @override
  Future<ActivityRecordItem> getRecordDetail(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/activity/$id');
      final body = response.data ?? <String, dynamic>{};
      final raw = body['record'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Activity record missing from response.');
      }
      return ActivityRecordItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to load activity details.');
    }
  }

  @override
  Future<ActivityRecordItem> createManualActivity(
    CreateManualActivityInput input,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/activity/manual',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['record'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Created activity missing from response.');
      }
      return ActivityRecordItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to log manual activity.');
    }
  }

  @override
  Future<WorkoutRecordItem> createManualWorkout(
    CreateManualWorkoutInput input,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/activity/workouts',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['workout'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Created workout missing from response.');
      }
      return WorkoutRecordItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to log workout.');
    }
  }

  @override
  Future<void> deleteActivityRecord(String id) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/activity/$id');
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to delete activity record.');
    }
  }
}
