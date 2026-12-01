import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_cache_store.dart';
import '../domain/health_models.dart';

abstract interface class HealthMetricsRepository {
  Future<HeartRateTrendSummary> fetchHeartRateSummary({int days = 7});

  Future<HeartRateSampleItem> createManualHeartRate(
    CreateManualHeartRateInput input,
  );

  Future<SleepTrendSummary> fetchSleepSummary({int days = 7});

  Future<SleepNightRecord> createManualSleep(
    CreateManualSleepInput input,
  );
}

class RemoteHealthMetricsRepository implements HealthMetricsRepository {
  RemoteHealthMetricsRepository(
    this._dio, {
    OfflineCacheStore? cacheStore,
  }) : _cacheStore = cacheStore ?? OfflineCacheStore();

  final Dio _dio;
  final OfflineCacheStore _cacheStore;

  String _hrCacheKey(int days) => 'wearsync_cached_hr_${days}_v1';
  String _sleepCacheKey(int days) => 'wearsync_cached_sleep_${days}_v1';

  @override
  Future<HeartRateTrendSummary> fetchHeartRateSummary({int days = 7}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/metrics/heart-rate',
        queryParameters: {'days': days},
      );
      final body = response.data ?? <String, dynamic>{};
      final rawSummary = body['summary'] as Map<String, dynamic>?;
      if (rawSummary == null) {
        throw const NetworkFailure('Heart-rate summary missing from response.');
      }
      await _cacheStore.writeJson(_hrCacheKey(days), rawSummary);
      return HeartRateTrendSummary.fromApiJson(rawSummary);
    } on DioException catch (e) {
      if (isTransientNetworkError(e)) {
        final cached = await _cacheStore.readJson(_hrCacheKey(days));
        if (cached != null) {
          return HeartRateTrendSummary.fromApiJson(
            cached.payload,
            isCachedOffline: true,
          );
        }
      }
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to load heart-rate metrics.');
    }
  }

  @override
  Future<HeartRateSampleItem> createManualHeartRate(
    CreateManualHeartRateInput input,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/metrics/heart-rate/manual',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['record'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Created heart-rate record missing.');
      }
      return HeartRateSampleItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to log manual heart rate.');
    }
  }

  @override
  Future<SleepTrendSummary> fetchSleepSummary({int days = 7}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/metrics/sleep',
        queryParameters: {'days': days},
      );
      final body = response.data ?? <String, dynamic>{};
      final rawSummary = body['summary'] as Map<String, dynamic>?;
      if (rawSummary == null) {
        throw const NetworkFailure('Sleep summary missing from response.');
      }
      await _cacheStore.writeJson(_sleepCacheKey(days), rawSummary);
      return SleepTrendSummary.fromApiJson(rawSummary);
    } on DioException catch (e) {
      if (isTransientNetworkError(e)) {
        final cached = await _cacheStore.readJson(_sleepCacheKey(days));
        if (cached != null) {
          return SleepTrendSummary.fromApiJson(
            cached.payload,
            isCachedOffline: true,
          );
        }
      }
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to load sleep metrics.');
    }
  }

  @override
  Future<SleepNightRecord> createManualSleep(
    CreateManualSleepInput input,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/metrics/sleep/manual',
        data: input.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['record'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Created sleep record missing.');
      }
      return SleepNightRecord.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to log manual sleep.');
    }
  }
}
