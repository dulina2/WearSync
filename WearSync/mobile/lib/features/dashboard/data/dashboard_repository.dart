import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_cache_store.dart';
import '../domain/dashboard_models.dart';

abstract interface class DashboardRepository {
  Future<DashboardSummary> fetchSummary(DashboardTimeframe timeframe);
  DashboardSummary buildDemoPreview(DashboardTimeframe timeframe);
}

class RemoteDashboardRepository implements DashboardRepository {
  RemoteDashboardRepository({
    required Dio dio,
    OfflineCacheStore? cacheStore,
  })  : _dio = dio,
        _cacheStore = cacheStore ?? OfflineCacheStore();

  final Dio _dio;
  final OfflineCacheStore _cacheStore;

  String _cacheKey(DashboardTimeframe timeframe) =>
      'wearsync_cached_dashboard_${timeframe.name}';

  @override
  Future<DashboardSummary> fetchSummary(DashboardTimeframe timeframe) async {
    final now = DateTime.now();
    final formatter = DateFormat('yyyy-MM-dd');

    final (endpoint, queryDate) = switch (timeframe) {
      DashboardTimeframe.today => ('/activity/daily', formatter.format(now)),
      DashboardTimeframe.yesterday => (
          '/activity/daily',
          formatter.format(now.subtract(const Duration(days: 1))),
        ),
      DashboardTimeframe.weekly => ('/activity/weekly', formatter.format(now)),
      DashboardTimeframe.monthly => ('/activity/monthly', formatter.format(now)),
    };

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        endpoint,
        queryParameters: {'date': queryDate},
      );
      final body = response.data ?? <String, dynamic>{};
      final summaryJson =
          (body['summary'] as Map<String, dynamic>?) ?? <String, dynamic>{};

      await _cacheStore.writeJson(_cacheKey(timeframe), summaryJson);
      return DashboardSummary.fromApiJson(summaryJson, timeframe);
    } on DioException catch (error) {
      if (isTransientNetworkError(error)) {
        final cached = await _cacheStore.readJson(_cacheKey(timeframe));
        if (cached != null) {
          return DashboardSummary.fromApiJson(cached.payload, timeframe)
              .copyWith(isCachedOffline: true);
        }
      }
      throw mapDioException(error);
    }
  }

  @override
  DashboardSummary buildDemoPreview(DashboardTimeframe timeframe) {
    return DashboardSummary.demoSample(timeframe);
  }
}
