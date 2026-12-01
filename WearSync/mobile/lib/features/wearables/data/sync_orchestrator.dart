import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_cache_store.dart';
import '../../../core/offline/offline_sync_queue.dart';
import '../domain/wearable_data_provider.dart';
import 'ble_gatt_provider.dart';
import 'health_connect_provider.dart';
import 'platform_provider_stubs.dart';
import 'wearable_deduplicator.dart';

class SyncLogEntry {
  const SyncLogEntry({
    required this.id,
    required this.deviceId,
    required this.dataSource,
    required this.status,
    required this.recordsSynced,
    required this.startedAt,
    this.deviceName,
  });

  final String id;
  final String deviceId;
  final String dataSource;
  final String status;
  final int recordsSynced;
  final DateTime startedAt;
  final String? deviceName;

  factory SyncLogEntry.fromJson(Map<String, dynamic> json) {
    final device = json['device'] as Map<String, dynamic>?;
    return SyncLogEntry(
      id: (json['id'] ?? '').toString(),
      deviceId: (json['deviceId'] ?? '').toString(),
      dataSource: (json['dataSource'] ?? '').toString(),
      status: (json['status'] ?? 'SUCCESS').toString(),
      recordsSynced: (json['recordsSynced'] as num?)?.toInt() ?? 0,
      startedAt:
          DateTime.tryParse((json['startedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      deviceName: device?['name']?.toString(),
    );
  }
}

class WearableProviderRegistry {
  WearableProviderRegistry(List<WearableDataProvider> providers)
      : _providers = {
          for (final provider in providers) provider.providerId: provider,
        };

  final Map<String, WearableDataProvider> _providers;

  List<WearableDataProvider> get all => _providers.values.toList(growable: false);

  WearableDataProvider? byId(String providerId) => _providers[providerId];

  WearableDataProvider? byProvenance(DataProvenance provenance) {
    for (final provider in _providers.values) {
      if (provider.provenance == provenance) return provider;
    }
    return null;
  }
}

final wearableDeduplicatorProvider = Provider<WearableDeduplicator>((ref) {
  return WearableDeduplicator();
});

final wearableProviderRegistryProvider = Provider<WearableProviderRegistry>((ref) {
  return WearableProviderRegistry([
    ref.watch(healthConnectProviderInstance),
    HealthKitProviderStub(),
    ref.watch(bleGattProviderInstance),
  ]);
});

final wearableSyncOrchestratorProvider =
    Provider<WearableSyncOrchestrator>((ref) {
  return WearableSyncOrchestrator(
    dio: ref.watch(apiClientProvider),
    registry: ref.watch(wearableProviderRegistryProvider),
    deduplicator: ref.watch(wearableDeduplicatorProvider),
    onQueueOffline: (batch, scopedKeys) async {
      await ref
          .read(offlineSyncQueueProvider.notifier)
          .enqueueWearableBatch(batch, scopedDedupKeys: scopedKeys);
    },
  );
});

final syncLogsProvider = FutureProvider.autoDispose<List<SyncLogEntry>>((ref) {
  return ref.watch(wearableSyncOrchestratorProvider).fetchSyncLogs();
});

/// Orchestrates permission verification -> provider read -> deduplication ->
/// `/api/sync/batch` ingestion (with automatic offline queuing on network errors)
/// without ever fabricating unavailable sensor data.
class WearableSyncOrchestrator {
  WearableSyncOrchestrator({
    required Dio dio,
    required WearableProviderRegistry registry,
    required WearableDeduplicator deduplicator,
    Future<void> Function(WearableSyncBatch batch, List<String> scopedKeys)?
        onQueueOffline,
  })  : _dio = dio,
        _registry = registry,
        _deduplicator = deduplicator,
        _onQueueOffline = onQueueOffline;

  final Dio _dio;
  final WearableProviderRegistry _registry;
  final WearableDeduplicator _deduplicator;
  final Future<void> Function(WearableSyncBatch batch, List<String> scopedKeys)?
      _onQueueOffline;

  Future<WearableSyncReport> syncFromProvider({
    required String providerId,
    required WearableSyncWindow window,
    String? deviceId,
  }) async {
    final provider = _registry.byId(providerId);
    if (provider == null) {
      throw WearableFailure('Integration provider "$providerId" is not registered.');
    }

    final available = await provider.isAvailable();
    if (!available) {
      throw WearableFailure(
        '${provider.displayName} is unavailable on this device or OS.',
      );
    }

    final permission = await provider.checkPermissions();
    if (!permission.granted) {
      throw PermissionFailure(
        permission.rationale ??
            'Permission is required to read records from ${provider.displayName}.',
      );
    }

    final rawBatch = await provider.readRecords(window, deviceId: deviceId);
    if (rawBatch.provenance == DataProvenance.demo) {
      throw const ValidationFailure(
        'Demonstration data is read-only preview data and cannot be ingested as real telemetry.',
      );
    }

    final deduped = await _deduplicator.deduplicate(rawBatch);
    if (deduped.batch.isEmpty) {
      return WearableSyncReport(
        providerId: provider.providerId,
        provenance: provider.provenance,
        insertedCount: 0,
        skippedDuplicates: deduped.skippedDuplicates,
        syncedAt: DateTime.now().toUtc(),
        message: deduped.skippedDuplicates > 0
            ? 'All ${deduped.skippedDuplicates} records were already synchronized.'
            : 'No new wearable records found in this timeframe.',
      );
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/sync/batch',
        data: deduped.batch.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final inserted = (body['totalInserted'] as num?)?.toInt() ??
          deduped.batch.totalCount;
      final serverSkipped =
          (body['skippedDuplicates'] as num?)?.toInt() ?? 0;

      await _deduplicator.markKeysSynced(
        _deduplicator.extractScopedKeys(deduped.batch),
      );

      return WearableSyncReport(
        providerId: provider.providerId,
        provenance: provider.provenance,
        insertedCount: inserted,
        skippedDuplicates: deduped.skippedDuplicates + serverSkipped,
        syncedAt: DateTime.now().toUtc(),
        message: 'Synced $inserted new record${inserted == 1 ? '' : 's'}.',
      );
    } on DioException catch (e) {
      if (isTransientNetworkError(e) && _onQueueOffline != null) {
        final scopedKeys = _deduplicator.extractScopedKeys(deduped.batch);
        await _onQueueOffline!(deduped.batch, scopedKeys);
        return WearableSyncReport(
          providerId: provider.providerId,
          provenance: provider.provenance,
          insertedCount: 0,
          skippedDuplicates: deduped.skippedDuplicates,
          syncedAt: DateTime.now().toUtc(),
          wasQueuedOffline: true,
          message:
              'Offline: queued ${deduped.batch.totalCount} records for automatic retry.',
        );
      }
      throw mapDioException(e);
    }
  }

  Future<List<SyncLogEntry>> fetchSyncLogs({int limit = 20}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/sync/logs',
        queryParameters: {'limit': limit},
      );
      final body = response.data ?? <String, dynamic>{};
      final items = body['logs'] as List<dynamic>? ?? const [];
      return items
          .whereType<Map<String, dynamic>>()
          .map(SyncLogEntry.fromJson)
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load sync logs.');
    }
  }
}
