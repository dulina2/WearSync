import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_cache_store.dart';
import '../domain/goal_models.dart';

abstract interface class GoalsRepository {
  Future<List<ActivityGoalItem>> listGoals();

  Future<ActivityGoalItem> createGoal(CreateGoalInput input);

  Future<ActivityGoalItem> updateGoal(String goalId, UpdateGoalInput input);

  Future<void> deleteGoal(String goalId);
}

class RemoteGoalsRepository implements GoalsRepository {
  RemoteGoalsRepository(
    this._dio, {
    OfflineCacheStore? cacheStore,
  }) : _cacheStore = cacheStore ?? OfflineCacheStore();

  static const _cacheKey = 'wearsync_cached_goals_v1';
  final Dio _dio;
  final OfflineCacheStore _cacheStore;

  @override
  Future<List<ActivityGoalItem>> listGoals() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/goals');
      final body = response.data ?? <String, dynamic>{};
      final rawGoals = body['goals'] as List<dynamic>? ?? const [];
      final maps = rawGoals.whereType<Map<String, dynamic>>().toList();
      await _cacheStore.writeList(_cacheKey, maps);
      return maps.map(ActivityGoalItem.fromJson).toList();
    } on DioException catch (e) {
      if (isTransientNetworkError(e)) {
        final cached = await _cacheStore.readList(_cacheKey);
        if (cached != null) {
          return cached.items.map(ActivityGoalItem.fromJson).toList();
        }
      }
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load activity goals.');
    }
  }

  @override
  Future<ActivityGoalItem> createGoal(CreateGoalInput input) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/goals',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['goal'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Created goal missing from server response.');
      }
      return ActivityGoalItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to create activity goal.');
    }
  }

  @override
  Future<ActivityGoalItem> updateGoal(
    String goalId,
    UpdateGoalInput input,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/goals/$goalId',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['goal'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Updated goal missing from server response.');
      }
      return ActivityGoalItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to update activity goal.');
    }
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    try {
      await _dio.delete<Map<String, dynamic>>('/goals/$goalId');
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to delete activity goal.');
    }
  }
}
