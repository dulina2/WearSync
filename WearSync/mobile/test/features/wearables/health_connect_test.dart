import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/wearables/data/health_connect_provider.dart';
import 'package:wearsync/features/wearables/data/sync_orchestrator.dart';
import 'package:wearsync/features/wearables/data/wearable_deduplicator.dart';
import 'package:wearsync/features/wearables/presentation/health_connect_screen.dart';

class _FakeHealthConnectGateway implements HealthConnectGateway {
  _FakeHealthConnectGateway({
    required this.availability,
    required this.granted,
    this.points = const [],
  });

  final HealthConnectAvailability availability;
  bool granted;
  final List<HealthConnectPoint> points;

  @override
  Future<HealthConnectAvailability> checkAvailability() async => availability;

  @override
  Future<List<HealthConnectPoint>> fetchPoints(
    DateTime startAt,
    DateTime endAt,
  ) async =>
      points;

  @override
  Future<bool> hasPermissions() async => granted;

  @override
  Future<void> installHealthConnect() async {}

  @override
  Future<bool> requestPermissions() async {
    granted = true;
    return true;
  }
}

class _FakeAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '{"success":true,"totalInserted":2,"skippedDuplicates":0}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 13 Android Health Connect Integration', () {
    test('normalizes steps, distance, heart rate, sleep, and workouts deterministically',
        () {
      final provider = HealthConnectWearableProvider(
        gateway: _FakeHealthConnectGateway(
          availability: HealthConnectAvailability.available,
          granted: true,
        ),
      );

      final t0 = DateTime.utc(2026, 12, 1, 7, 15);
      final t1 = DateTime.utc(2026, 12, 1, 7, 45);
      final sleepStart = DateTime.utc(2026, 11, 30, 23, 0);
      final sleepEnd = DateTime.utc(2026, 12, 1, 6, 30);

      final batch = provider.normalizePoints([
        HealthConnectPoint(
          id: 's1',
          kind: HealthConnectPointKind.steps,
          numericValue: 2100,
          startAt: t0,
          endAt: t1,
        ),
        HealthConnectPoint(
          id: 'd1',
          kind: HealthConnectPointKind.distanceMeters,
          numericValue: 1580.4,
          startAt: t0,
          endAt: t1,
        ),
        HealthConnectPoint(
          id: 'hr1',
          kind: HealthConnectPointKind.heartRateBpm,
          numericValue: 74,
          startAt: t0,
          endAt: t0,
        ),
        HealthConnectPoint(
          id: 'sl1',
          kind: HealthConnectPointKind.sleepDeep,
          numericValue: 90,
          startAt: sleepStart,
          endAt: sleepStart.add(const Duration(minutes: 90)),
        ),
        HealthConnectPoint(
          id: 'sl2',
          kind: HealthConnectPointKind.sleepLight,
          numericValue: 360,
          startAt: sleepStart.add(const Duration(minutes: 90)),
          endAt: sleepEnd,
        ),
        HealthConnectPoint(
          id: 'wk1',
          kind: HealthConnectPointKind.workout,
          numericValue: 30,
          startAt: t0,
          endAt: t1,
          workoutType: 'RUNNING',
          workoutDistanceMeters: 4200,
          workoutCaloriesKcal: 310,
        ),
      ]);

      expect(batch.provenance, DataProvenance.healthConnect);
      expect(batch.activityRecords.single.steps, 2100);
      expect(batch.activityRecords.single.distanceMeters, 1580.4);
      expect(batch.heartRateRecords.single.bpm, 74);
      expect(batch.sleepRecords.single.durationMinutes, 450);
      expect(batch.sleepRecords.single.deepMinutes, 90);
      expect(batch.workoutRecords.single.workoutType, 'RUNNING');
    });

    testWidgets('prompts install CTA when Health Connect is missing',
        (tester) async {
      final gateway = _FakeHealthConnectGateway(
        availability: HealthConnectAvailability.needsInstallOrUpdate,
        granted: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectGatewayProvider.overrideWithValue(gateway),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HealthConnectScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Health Connect App Required'), findsOneWidget);
      expect(find.text('Install / Update Health Connect'), findsOneWidget);
    });

    testWidgets('shows sync controls and report when authorized',
        (tester) async {
      final t0 = DateTime.utc(2026, 12, 1, 8, 0);
      final gateway = _FakeHealthConnectGateway(
        availability: HealthConnectAvailability.available,
        granted: true,
        points: [
          HealthConnectPoint(
            id: 's1',
            kind: HealthConnectPointKind.steps,
            numericValue: 900,
            startAt: t0,
            endAt: t0.add(const Duration(minutes: 20)),
          ),
        ],
      );

      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'));
      dio.httpClientAdapter = _FakeAdapter();
      final hcProvider = HealthConnectWearableProvider(gateway: gateway);
      final orchestrator = WearableSyncOrchestrator(
        dio: dio,
        registry: WearableProviderRegistry([hcProvider]),
        deduplicator: WearableDeduplicator(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            healthConnectGatewayProvider.overrideWithValue(gateway),
            healthConnectProviderInstance.overrideWithValue(hcProvider),
            wearableSyncOrchestratorProvider.overrideWithValue(orchestrator),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HealthConnectScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Connected & Authorized'), findsOneWidget);
      await tester.tap(find.text('Sync Last 24 Hours'));
      await tester.pumpAndSettle();

      expect(find.text('Last Health Connect Sync'), findsOneWidget);
      expect(find.text('Inserted: 2 · Skipped duplicates: 0'), findsOneWidget);
    });
  });
}
