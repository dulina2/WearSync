import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/errors/app_failure.dart';
import 'package:wearsync/core/network/api_client.dart';
import 'package:wearsync/core/offline/offline_cache_store.dart';
import 'package:wearsync/core/offline/offline_sync_queue.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/core/widgets/widgets.dart';
import 'package:wearsync/features/activity/domain/activity_models.dart';
import 'package:wearsync/features/dashboard/data/dashboard_repository.dart';
import 'package:wearsync/features/dashboard/domain/dashboard_models.dart';
import 'package:wearsync/features/health/data/health_repository.dart';
import 'package:wearsync/features/health/domain/health_models.dart';
import 'package:wearsync/features/health/presentation/health_controller.dart';
import 'package:wearsync/features/wearables/data/sync_orchestrator.dart';
import 'package:wearsync/features/wearables/data/wearable_deduplicator.dart';
import 'package:wearsync/features/wearables/domain/wearable_data_provider.dart';

class _StubHttpAdapter implements HttpClientAdapter {
  _StubHttpAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakeWearableProvider implements WearableDataProvider {
  _FakeWearableProvider(this._batch);

  final WearableSyncBatch _batch;

  @override
  Future<WearablePermissionStatus> checkPermissions() async =>
      const WearablePermissionStatus(granted: true, canRequest: true);

  @override
  String get displayName => 'Health Connect';

  @override
  Future<bool> isAvailable() async => true;

  @override
  DataProvenance get provenance => DataProvenance.healthConnect;

  @override
  String get providerId => 'health_connect';

  @override
  Future<WearableSyncBatch> readRecords(
    WearableSyncWindow window, {
    String? deviceId,
  }) async =>
      _batch;

  @override
  Future<WearablePermissionStatus> requestPermissions() => checkPermissions();

  @override
  Set<WearableCapability> get supportedCapabilities => {
        WearableCapability.steps,
        WearableCapability.heartRate,
      };
}

class _OfflineManualHealthRepository implements HealthMetricsRepository {
  @override
  Future<HeartRateSampleItem> createManualHeartRate(
    CreateManualHeartRateInput input,
  ) async {
    throw const NetworkFailure('Offline socket error');
  }

  @override
  Future<SleepNightRecord> createManualSleep(
    CreateManualSleepInput input,
  ) async {
    throw const NetworkFailure('Offline socket error');
  }

  @override
  Future<HeartRateTrendSummary> fetchHeartRateSummary({int days = 7}) async {
    return const HeartRateTrendSummary(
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
    );
  }

  @override
  Future<SleepTrendSummary> fetchSleepSummary({int days = 7}) async {
    return const SleepTrendSummary(
      days: 7,
      totalNights: 0,
      avgDurationMinutes: 0,
      provenance: null,
      isDemo: false,
      disclaimer: AppConstants.healthDisclaimer,
      nights: [],
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 20 Offline Cache & Sync Retry Engine', () {
    test('OfflineCacheStore writes envelopes and reads legacy JSON maps',
        () async {
      final store = OfflineCacheStore();
      await store.writeJson('test_key', {'steps': 4200});

      final cached = await store.readJson('test_key');
      expect(cached, isNotNull);
      expect(cached!.payload['steps'], 4200);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('legacy_key', jsonEncode({'steps': 3100}));
      final legacy = await store.readJson('legacy_key');
      expect(legacy?.payload['steps'], 3100);
    });

    test(
        'RemoteDashboardRepository caches online data and serves offline fallback on connectionError',
        () async {
      var failOffline = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.wearsync.test'));
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (failOffline) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return ResponseBody.fromString(
          jsonEncode({
            'summary': {
              'totalSteps': 8450,
              'totalDistanceMeters': 6200,
              'totalActiveMinutes': 55,
              'dailyStepGoal': 10000,
              'primarySource': 'HEALTH_CONNECT',
              'series': [],
              'recentRecords': [],
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repo = RemoteDashboardRepository(dio: dio);
      final live = await repo.fetchSummary(DashboardTimeframe.today);
      expect(live.totalSteps, 8450);
      expect(live.isCachedOffline, isFalse);

      failOffline = true;
      final cached = await repo.fetchSummary(DashboardTimeframe.today);
      expect(cached.totalSteps, 8450);
      expect(cached.isCachedOffline, isTrue);
    });

    test(
        'WearableSyncOrchestrator queues batch offline and OfflineSyncQueue flushes + marks deduplicator keys',
        () async {
      var offline = true;
      final postedEndpoints = <String>[];

      final dio = Dio(BaseOptions(baseUrl: 'https://api.wearsync.test'));
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        if (offline) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        postedEndpoints.add(options.path);
        return ResponseBody.fromString(
          jsonEncode({'totalInserted': 1, 'skippedDuplicates': 0}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final deduplicator = WearableDeduplicator();
      final batch = WearableSyncBatch(
        provenance: DataProvenance.healthConnect,
        activityRecords: [
          NormalizedActivitySample(
            externalRecordId: 'hc-step-101',
            steps: 1200,
            distanceMeters: 900,
            activeMinutes: 12,
            recordedStartAt: DateTime.utc(2026, 12, 1, 8),
            recordedEndAt: DateTime.utc(2026, 12, 1, 9),
          ),
        ],
      );

      final container = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(dio),
          wearableDeduplicatorProvider.overrideWithValue(deduplicator),
        ],
      );
      addTearDown(container.dispose);

      final orchestrator = WearableSyncOrchestrator(
        dio: dio,
        registry: WearableProviderRegistry([_FakeWearableProvider(batch)]),
        deduplicator: deduplicator,
        onQueueOffline: (b, keys) async {
          await container
              .read(offlineSyncQueueProvider.notifier)
              .enqueueWearableBatch(b, scopedDedupKeys: keys);
        },
      );

      final report = await orchestrator.syncFromProvider(
        providerId: 'health_connect',
        window: WearableSyncWindow.lastHours(6),
      );

      expect(report.wasQueuedOffline, isTrue);
      expect(report.insertedCount, 0);

      final queuedState = container.read(offlineSyncQueueProvider).valueOrNull;
      expect(queuedState?.pendingCount, 1);

      // Reconnect and flush queue
      offline = false;
      final flushResult =
          await container.read(offlineSyncQueueProvider.notifier).flushQueue();

      expect(flushResult.succeededCount, 1);
      expect(flushResult.remainingCount, 0);
      expect(postedEndpoints, ['/sync/batch']);

      final knownKeys = await deduplicator.loadKnownKeys();
      expect(knownKeys, contains('HEALTH_CONNECT::activity:hc-step-101'));
    });

    test(
        'HeartRateController queues manual BPM entry offline on NetworkFailure',
        () async {
      final container = ProviderContainer(
        overrides: [
          healthMetricsRepositoryProvider
              .overrideWithValue(_OfflineManualHealthRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(heartRateControllerProvider.future);
      final syncedOnline = await container
          .read(heartRateControllerProvider.notifier)
          .logManualHeartRate(
            CreateManualHeartRateInput(
              bpm: 74,
              context: HeartRateMeasurementContext.resting,
              measuredAt: DateTime.utc(2026, 12, 1, 10),
            ),
          );

      expect(syncedOnline, isFalse);
      final queue = container.read(offlineSyncQueueProvider).valueOrNull;
      expect(queue?.pendingCount, 1);
      expect(
        queue?.operations.first.type,
        QueuedOperationType.manualHeartRate,
      );
      final hrState = container.read(heartRateControllerProvider).valueOrNull;
      expect(hrState?.summary.latestBpm, 74);
      expect(hrState?.summary.isCachedOffline, isTrue);
    });

    testWidgets(
        'WearSyncOfflineBanner displays pending queue status and triggers Sync Now',
        (tester) async {
      var retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: WearSyncOfflineBanner(
              isOffline: false,
              pendingCount: 2,
              onRetrySync: () => retried = true,
            ),
          ),
        ),
      );

      expect(find.text('2 queued records waiting to sync.'), findsOneWidget);
      await tester.tap(find.text('Sync Now'));
      expect(retried, isTrue);
    });
  });
}
