import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/errors/app_failure.dart';
import 'package:wearsync/features/wearables/data/sync_orchestrator.dart';
import 'package:wearsync/features/wearables/data/wearable_deduplicator.dart';
import 'package:wearsync/features/wearables/domain/wearable_data_provider.dart';

class _MockAdapter implements HttpClientAdapter {
  _MockAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

class _ConfigurableProvider implements WearableDataProvider {
  _ConfigurableProvider({
    required this.available,
    required this.granted,
    required this.batch,
  });

  final bool available;
  final bool granted;
  final WearableSyncBatch batch;

  @override
  String get providerId => 'test_health_connect';

  @override
  String get displayName => 'Test Health Connect';

  @override
  DataProvenance get provenance => DataProvenance.healthConnect;

  @override
  Set<WearableCapability> get supportedCapabilities => const {
        WearableCapability.steps,
        WearableCapability.heartRate,
      };

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<WearablePermissionStatus> checkPermissions() async =>
      WearablePermissionStatus(
        granted: granted,
        canRequest: true,
        rationale: granted ? null : 'Health Connect permission not granted.',
      );

  @override
  Future<WearablePermissionStatus> requestPermissions() => checkPermissions();

  @override
  Future<WearableSyncBatch> readRecords(
    WearableSyncWindow window, {
    String? deviceId,
  }) async =>
      batch;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 12 Wearable Integration Architecture', () {
    test('WearableDeduplicator removes in-batch and previously synced duplicates',
        () async {
      final deduplicator = WearableDeduplicator();
      final t0 = DateTime.utc(2026, 12, 1, 8, 0);
      final t1 = DateTime.utc(2026, 12, 1, 9, 0);

      final initialBatch = WearableSyncBatch(
        provenance: DataProvenance.healthConnect,
        activityRecords: [
          NormalizedActivitySample(
            externalRecordId: 'rec-1',
            steps: 1200,
            distanceMeters: 900,
            activeMinutes: 12,
            recordedStartAt: t0,
            recordedEndAt: t1,
          ),
          NormalizedActivitySample(
            externalRecordId: 'rec-1',
            steps: 1200,
            distanceMeters: 900,
            activeMinutes: 12,
            recordedStartAt: t0,
            recordedEndAt: t1,
          ),
        ],
        heartRateRecords: [
          NormalizedHeartRateSample(
            externalRecordId: 'hr-1',
            bpm: 68,
            measuredAt: t0,
          ),
        ],
      );

      final firstResult = await deduplicator.deduplicate(initialBatch);
      expect(firstResult.batch.activityRecords.length, 1);
      expect(firstResult.batch.heartRateRecords.length, 1);
      expect(firstResult.skippedDuplicates, 1);

      await deduplicator.markKeysSynced(
        deduplicator.extractScopedKeys(firstResult.batch),
      );

      final secondResult = await deduplicator.deduplicate(initialBatch);
      expect(secondResult.batch.isEmpty, isTrue);
      expect(secondResult.skippedDuplicates, 3);
    });

    test('WearableSyncOrchestrator throws PermissionFailure when permission is denied',
        () async {
      final dio = Dio();
      final registry = WearableProviderRegistry([
        _ConfigurableProvider(
          available: true,
          granted: false,
          batch: const WearableSyncBatch(provenance: DataProvenance.healthConnect),
        ),
      ]);
      final orchestrator = WearableSyncOrchestrator(
        dio: dio,
        registry: registry,
        deduplicator: WearableDeduplicator(),
      );

      await expectLater(
        () => orchestrator.syncFromProvider(
          providerId: 'test_health_connect',
          window: WearableSyncWindow.lastHours(12),
        ),
        throwsA(isA<PermissionFailure>()),
      );
    });

    test('WearableSyncOrchestrator uploads deduplicated records and returns report',
        () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _MockAdapter((options) async {
        expect(options.path, '/sync/batch');
        return ResponseBody.fromString(
          '{"success":true,"totalInserted":1,"skippedDuplicates":0}',
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final t0 = DateTime.utc(2026, 12, 1, 8, 0);
      final t1 = DateTime.utc(2026, 12, 1, 9, 0);

      final registry = WearableProviderRegistry([
        _ConfigurableProvider(
          available: true,
          granted: true,
          batch: WearableSyncBatch(
            provenance: DataProvenance.healthConnect,
            activityRecords: [
              NormalizedActivitySample(
                externalRecordId: 'hc-100',
                steps: 1500,
                distanceMeters: 1120,
                activeMinutes: 14,
                recordedStartAt: t0,
                recordedEndAt: t1,
              ),
            ],
          ),
        ),
      ]);

      final orchestrator = WearableSyncOrchestrator(
        dio: dio,
        registry: registry,
        deduplicator: WearableDeduplicator(),
      );

      final report = await orchestrator.syncFromProvider(
        providerId: 'test_health_connect',
        window: WearableSyncWindow.lastHours(6),
      );

      expect(report.insertedCount, 1);
      expect(report.skippedDuplicates, 0);
      expect(report.provenance, DataProvenance.healthConnect);
    });
  });
}
