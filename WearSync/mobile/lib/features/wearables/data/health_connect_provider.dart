import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/wearable_data_provider.dart';

enum HealthConnectAvailability {
  available,
  needsInstallOrUpdate,
  unsupportedPlatform,
}

enum HealthConnectPointKind {
  steps,
  distanceMeters,
  activeCalories,
  heartRateBpm,
  sleepAsleep,
  sleepDeep,
  sleepLight,
  sleepRem,
  sleepAwake,
  workout,
}

/// Platform-agnostic Health Connect record representation enabling clean unit tests.
class HealthConnectPoint {
  const HealthConnectPoint({
    required this.id,
    required this.kind,
    required this.numericValue,
    required this.startAt,
    required this.endAt,
    this.workoutType,
    this.workoutDistanceMeters,
    this.workoutCaloriesKcal,
  });

  final String id;
  final HealthConnectPointKind kind;
  final double numericValue;
  final DateTime startAt;
  final DateTime endAt;
  final String? workoutType;
  final double? workoutDistanceMeters;
  final double? workoutCaloriesKcal;
}

abstract interface class HealthConnectGateway {
  Future<HealthConnectAvailability> checkAvailability();

  Future<void> installHealthConnect();

  Future<bool> hasPermissions();

  Future<bool> requestPermissions();

  Future<List<HealthConnectPoint>> fetchPoints(
    DateTime startAt,
    DateTime endAt,
  );
}

/// Concrete gateway backed by `package:health` (Android Health Connect SDK).
class FlutterHealthConnectGateway implements HealthConnectGateway {
  FlutterHealthConnectGateway({Health? health}) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  static const List<HealthDataType> readTypes = [
    HealthDataType.STEPS,
    HealthDataType.DISTANCE_DELTA,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.HEART_RATE,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_REM,
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.WORKOUT,
  ];

  static final List<HealthDataAccess> readPermissions = List.filled(
    readTypes.length,
    HealthDataAccess.READ,
    growable: false,
  );

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _ensureConfigured() async {
    if (!_configured) {
      await _health.configure();
      _configured = true;
    }
  }

  @override
  Future<HealthConnectAvailability> checkAvailability() async {
    if (!_isAndroid) {
      return HealthConnectAvailability.unsupportedPlatform;
    }
    await _ensureConfigured();
    final available = await _health.isHealthConnectAvailable();
    return available
        ? HealthConnectAvailability.available
        : HealthConnectAvailability.needsInstallOrUpdate;
  }

  @override
  Future<void> installHealthConnect() async {
    if (!_isAndroid) return;
    await _ensureConfigured();
    await _health.installHealthConnect();
  }

  @override
  Future<bool> hasPermissions() async {
    if (!_isAndroid) return false;
    await _ensureConfigured();
    final result = await _health.hasPermissions(
      readTypes,
      permissions: readPermissions,
    );
    return result ?? false;
  }

  @override
  Future<bool> requestPermissions() async {
    if (!_isAndroid) return false;
    await _ensureConfigured();
    return _health.requestAuthorization(
      readTypes,
      permissions: readPermissions,
    );
  }

  @override
  Future<List<HealthConnectPoint>> fetchPoints(
    DateTime startAt,
    DateTime endAt,
  ) async {
    if (!_isAndroid) return const [];
    await _ensureConfigured();

    final rawPoints = await _health.getHealthDataFromTypes(
      startTime: startAt,
      endTime: endAt,
      types: readTypes,
    );
    final deduped = Health().removeDuplicates(rawPoints);

    final mapped = <HealthConnectPoint>[];
    for (final point in deduped) {
      final value = point.value;
      final baseId =
          '${point.type.name}_${point.sourceId}_${point.dateFrom.millisecondsSinceEpoch}_${point.dateTo.millisecondsSinceEpoch}';

      if (point.type == HealthDataType.WORKOUT && value is WorkoutHealthValue) {
        mapped.add(
          HealthConnectPoint(
            id: point.uuid.isNotEmpty ? point.uuid : baseId,
            kind: HealthConnectPointKind.workout,
            numericValue: point.dateTo
                .difference(point.dateFrom)
                .inMinutes
                .clamp(1, 1440)
                .toDouble(),
            startAt: point.dateFrom.toUtc(),
            endAt: point.dateTo.toUtc(),
            workoutType: value.workoutActivityType.name,
            workoutDistanceMeters: value.totalDistance?.toDouble(),
            workoutCaloriesKcal: value.totalEnergyBurned?.toDouble(),
          ),
        );
        continue;
      }

      final numeric = value is NumericHealthValue
          ? value.numericValue.toDouble()
          : 0.0;

      final kind = switch (point.type) {
        HealthDataType.STEPS => HealthConnectPointKind.steps,
        HealthDataType.DISTANCE_DELTA => HealthConnectPointKind.distanceMeters,
        HealthDataType.ACTIVE_ENERGY_BURNED =>
          HealthConnectPointKind.activeCalories,
        HealthDataType.HEART_RATE => HealthConnectPointKind.heartRateBpm,
        HealthDataType.SLEEP_ASLEEP => HealthConnectPointKind.sleepAsleep,
        HealthDataType.SLEEP_DEEP => HealthConnectPointKind.sleepDeep,
        HealthDataType.SLEEP_LIGHT => HealthConnectPointKind.sleepLight,
        HealthDataType.SLEEP_REM => HealthConnectPointKind.sleepRem,
        HealthDataType.SLEEP_AWAKE => HealthConnectPointKind.sleepAwake,
        _ => null,
      };

      if (kind != null) {
        mapped.add(
          HealthConnectPoint(
            id: point.uuid.isNotEmpty ? point.uuid : baseId,
            kind: kind,
            numericValue: numeric,
            startAt: point.dateFrom.toUtc(),
            endAt: point.dateTo.toUtc(),
          ),
        );
      }
    }

    return mapped;
  }
}

final healthConnectGatewayProvider = Provider<HealthConnectGateway>((ref) {
  return FlutterHealthConnectGateway();
});

final healthConnectProviderInstance =
    Provider<HealthConnectWearableProvider>((ref) {
  return HealthConnectWearableProvider(
    gateway: ref.watch(healthConnectGatewayProvider),
  );
});

/// Phase 13 Android Health Connect implementation of [WearableDataProvider].
class HealthConnectWearableProvider implements WearableDataProvider {
  HealthConnectWearableProvider({
    HealthConnectGateway? gateway,
  }) : _gateway = gateway ?? FlutterHealthConnectGateway();

  final HealthConnectGateway _gateway;

  @override
  String get providerId => 'health_connect';

  @override
  String get displayName => 'Android Health Connect';

  @override
  DataProvenance get provenance => DataProvenance.healthConnect;

  @override
  Set<WearableCapability> get supportedCapabilities => const {
        WearableCapability.steps,
        WearableCapability.distance,
        WearableCapability.calories,
        WearableCapability.heartRate,
        WearableCapability.sleep,
        WearableCapability.workouts,
      };

  Future<HealthConnectAvailability> checkSdkAvailability() {
    return _gateway.checkAvailability();
  }

  Future<void> launchInstallPrompt() {
    return _gateway.installHealthConnect();
  }

  @override
  Future<bool> isAvailable() async {
    return await _gateway.checkAvailability() ==
        HealthConnectAvailability.available;
  }

  @override
  Future<WearablePermissionStatus> checkPermissions() async {
    final availability = await _gateway.checkAvailability();
    if (availability == HealthConnectAvailability.unsupportedPlatform) {
      return const WearablePermissionStatus(
        granted: false,
        canRequest: false,
        rationale:
            'Android Health Connect is only available on Android 8+ devices. Use Apple HealthKit on iOS.',
      );
    }
    if (availability == HealthConnectAvailability.needsInstallOrUpdate) {
      return const WearablePermissionStatus(
        granted: false,
        canRequest: false,
        needsSettings: true,
        rationale:
            'Health Connect app must be installed or updated from Google Play before permissions can be granted.',
      );
    }

    final granted = await _gateway.hasPermissions();
    return WearablePermissionStatus(
      granted: granted,
      canRequest: !granted,
      rationale: granted
          ? 'Health Connect read access granted.'
          : 'Grant read-only access for steps, distance, calories, heart rate, sleep, and workouts.',
    );
  }

  @override
  Future<WearablePermissionStatus> requestPermissions() async {
    final availability = await _gateway.checkAvailability();
    if (availability != HealthConnectAvailability.available) {
      return checkPermissions();
    }

    final granted = await _gateway.requestPermissions();
    return WearablePermissionStatus(
      granted: granted,
      canRequest: !granted,
      needsSettings: !granted,
      rationale: granted
          ? 'Health Connect permissions authorized.'
          : 'Permission denied. You can enable WearSync permissions anytime inside Android Settings -> Health Connect.',
    );
  }

  @override
  Future<WearableSyncBatch> readRecords(
    WearableSyncWindow window, {
    String? deviceId,
  }) async {
    final points = await _gateway.fetchPoints(window.startAt, window.endAt);
    return normalizePoints(points, deviceId: deviceId);
  }

  /// Pure deterministic normalization mapping raw Health Connect samples into
  /// WearSync's unified sync batch format.
  WearableSyncBatch normalizePoints(
    List<HealthConnectPoint> points, {
    String? deviceId,
  }) {
    final activityBuckets = <String, _ActivityBucket>{};
    final heartRateSamples = <NormalizedHeartRateSample>[];
    final sleepWindows = <String, _SleepAccumulator>{};
    final workoutSamples = <NormalizedWorkoutSample>[];

    for (final p in points) {
      switch (p.kind) {
        case HealthConnectPointKind.steps:
        case HealthConnectPointKind.distanceMeters:
        case HealthConnectPointKind.activeCalories:
          final hourStart = DateTime.utc(
            p.startAt.year,
            p.startAt.month,
            p.startAt.day,
            p.startAt.hour,
          );
          final bucketKey = 'hc_hour_${hourStart.toIso8601String()}';
          final bucket = activityBuckets.putIfAbsent(
            bucketKey,
            () => _ActivityBucket(
              externalRecordId: bucketKey,
              startAt: hourStart,
              endAt: hourStart.add(const Duration(hours: 1)),
            ),
          );
          if (p.kind == HealthConnectPointKind.steps) {
            bucket.steps += p.numericValue.round();
            final mins = p.endAt.difference(p.startAt).inMinutes;
            if (mins > 0 && p.numericValue >= 50) {
              bucket.activeMinutes += mins.clamp(1, 60);
            }
          } else if (p.kind == HealthConnectPointKind.distanceMeters) {
            bucket.distanceMeters += p.numericValue;
          } else if (p.kind == HealthConnectPointKind.activeCalories) {
            bucket.caloriesKcal += p.numericValue;
          }
        case HealthConnectPointKind.heartRateBpm:
          final bpm = p.numericValue.round();
          if (bpm >= 25 && bpm <= 250) {
            heartRateSamples.add(
              NormalizedHeartRateSample(
                externalRecordId: 'hc_hr_${p.id}',
                bpm: bpm,
                measuredAt: p.startAt,
              ),
            );
          }
        case HealthConnectPointKind.sleepAsleep:
        case HealthConnectPointKind.sleepDeep:
        case HealthConnectPointKind.sleepLight:
        case HealthConnectPointKind.sleepRem:
        case HealthConnectPointKind.sleepAwake:
          final nightAnchor = DateTime.utc(
            p.endAt.year,
            p.endAt.month,
            p.endAt.day,
          );
          final sleepKey = 'hc_sleep_${nightAnchor.toIso8601String().split('T').first}';
          final acc = sleepWindows.putIfAbsent(
            sleepKey,
            () => _SleepAccumulator(
              externalRecordId: sleepKey,
              startAt: p.startAt,
              endAt: p.endAt,
            ),
          );
          if (p.startAt.isBefore(acc.startAt)) acc.startAt = p.startAt;
          if (p.endAt.isAfter(acc.endAt)) acc.endAt = p.endAt;
          final mins = p.endAt
              .difference(p.startAt)
              .inMinutes
              .clamp(1, 1440);
          if (p.kind == HealthConnectPointKind.sleepDeep) {
            acc.deepMinutes += mins;
          } else if (p.kind == HealthConnectPointKind.sleepLight) {
            acc.lightMinutes += mins;
          } else if (p.kind == HealthConnectPointKind.sleepRem) {
            acc.remMinutes += mins;
          } else if (p.kind == HealthConnectPointKind.sleepAwake) {
            acc.awakeMinutes += mins;
          } else {
            acc.asleepMinutes += mins;
          }
        case HealthConnectPointKind.workout:
          workoutSamples.add(
            NormalizedWorkoutSample(
              externalRecordId: 'hc_workout_${p.id}',
              workoutType: p.workoutType ?? 'OTHER',
              durationMinutes: p.numericValue.round().clamp(1, 1440),
              distanceMeters: p.workoutDistanceMeters,
              caloriesKcal: p.workoutCaloriesKcal,
              startedAt: p.startAt,
              endedAt: p.endAt,
            ),
          );
      }
    }

    final activitySamples = activityBuckets.values
        .where((b) => b.steps > 0 || b.distanceMeters > 0 || b.caloriesKcal > 0)
        .map(
          (b) => NormalizedActivitySample(
            externalRecordId: b.externalRecordId,
            steps: b.steps,
            distanceMeters: double.parse(b.distanceMeters.toStringAsFixed(2)),
            activeMinutes: b.activeMinutes.clamp(0, 60),
            caloriesKcal: b.caloriesKcal > 0
                ? double.parse(b.caloriesKcal.toStringAsFixed(2))
                : null,
            recordedStartAt: b.startAt,
            recordedEndAt: b.endAt,
          ),
        )
        .toList();

    final sleepSamples = sleepWindows.values.map((s) {
      final totalAsleep =
          s.deepMinutes + s.lightMinutes + s.remMinutes + s.asleepMinutes;
      final duration = totalAsleep > 0
          ? totalAsleep
          : s.endAt.difference(s.startAt).inMinutes.clamp(1, 1440);
      return NormalizedSleepSample(
        externalRecordId: s.externalRecordId,
        sleepStartAt: s.startAt,
        sleepEndAt: s.endAt,
        durationMinutes: duration,
        deepMinutes: s.deepMinutes > 0 ? s.deepMinutes : null,
        lightMinutes: s.lightMinutes > 0 ? s.lightMinutes : null,
        remMinutes: s.remMinutes > 0 ? s.remMinutes : null,
        awakeMinutes: s.awakeMinutes > 0 ? s.awakeMinutes : null,
      );
    }).toList();

    return WearableSyncBatch(
      provenance: DataProvenance.healthConnect,
      deviceId: deviceId,
      activityRecords: activitySamples,
      heartRateRecords: heartRateSamples,
      sleepRecords: sleepSamples,
      workoutRecords: workoutSamples,
    );
  }
}

class _ActivityBucket {
  _ActivityBucket({
    required this.externalRecordId,
    required this.startAt,
    required this.endAt,
  });

  final String externalRecordId;
  final DateTime startAt;
  final DateTime endAt;
  int steps = 0;
  double distanceMeters = 0;
  int activeMinutes = 0;
  double caloriesKcal = 0;
}

class _SleepAccumulator {
  _SleepAccumulator({
    required this.externalRecordId,
    required this.startAt,
    required this.endAt,
  });

  final String externalRecordId;
  DateTime startAt;
  DateTime endAt;
  int asleepMinutes = 0;
  int deepMinutes = 0;
  int lightMinutes = 0;
  int remMinutes = 0;
  int awakeMinutes = 0;
}
