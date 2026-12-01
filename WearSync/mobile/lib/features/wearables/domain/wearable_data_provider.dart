import '../../../core/constants/app_constants.dart';

/// Capabilities that a wearable adapter can advertise cleanly.
enum WearableCapability {
  steps,
  distance,
  activeMinutes,
  calories,
  heartRate,
  sleep,
  workouts,
  battery,
}

class WearableSyncWindow {
  WearableSyncWindow({
    required this.startAt,
    required this.endAt,
  }) : assert(!endAt.isBefore(startAt), 'endAt must not precede startAt');

  final DateTime startAt;
  final DateTime endAt;

  factory WearableSyncWindow.lastHours([int hours = 24]) {
    final now = DateTime.now().toUtc();
    return WearableSyncWindow(
      startAt: now.subtract(Duration(hours: hours)),
      endAt: now,
    );
  }
}

class WearablePermissionStatus {
  const WearablePermissionStatus({
    required this.granted,
    required this.canRequest,
    this.needsSettings = false,
    this.rationale,
  });

  final bool granted;
  final bool canRequest;
  final bool needsSettings;
  final String? rationale;
}

class NormalizedActivitySample {
  const NormalizedActivitySample({
    required this.externalRecordId,
    required this.steps,
    required this.distanceMeters,
    required this.activeMinutes,
    required this.recordedStartAt,
    required this.recordedEndAt,
    this.caloriesKcal,
  });

  final String externalRecordId;
  final int steps;
  final double distanceMeters;
  final int activeMinutes;
  final double? caloriesKcal;
  final DateTime recordedStartAt;
  final DateTime recordedEndAt;

  Map<String, dynamic> toJson() => {
        'externalRecordId': externalRecordId,
        'steps': steps,
        'distanceMeters': distanceMeters,
        'activeMinutes': activeMinutes,
        if (caloriesKcal != null) 'caloriesKcal': caloriesKcal,
        'recordedStartAt': recordedStartAt.toUtc().toIso8601String(),
        'recordedEndAt': recordedEndAt.toUtc().toIso8601String(),
      };
}

class NormalizedHeartRateSample {
  const NormalizedHeartRateSample({
    required this.externalRecordId,
    required this.bpm,
    required this.measuredAt,
    this.context = 'UNSPECIFIED',
  });

  final String externalRecordId;
  final int bpm;
  final String context;
  final DateTime measuredAt;

  Map<String, dynamic> toJson() => {
        'externalRecordId': externalRecordId,
        'bpm': bpm,
        'measurementContext': context,
        'measuredAt': measuredAt.toUtc().toIso8601String(),
      };
}

class NormalizedSleepSample {
  const NormalizedSleepSample({
    required this.externalRecordId,
    required this.sleepStartAt,
    required this.sleepEndAt,
    required this.durationMinutes,
    this.deepMinutes,
    this.lightMinutes,
    this.remMinutes,
    this.awakeMinutes,
  });

  final String externalRecordId;
  final DateTime sleepStartAt;
  final DateTime sleepEndAt;
  final int durationMinutes;
  final int? deepMinutes;
  final int? lightMinutes;
  final int? remMinutes;
  final int? awakeMinutes;

  Map<String, dynamic> toJson() => {
        'externalRecordId': externalRecordId,
        'sleepStartAt': sleepStartAt.toUtc().toIso8601String(),
        'sleepEndAt': sleepEndAt.toUtc().toIso8601String(),
        'durationMinutes': durationMinutes,
        if (deepMinutes != null) 'deepMinutes': deepMinutes,
        if (lightMinutes != null) 'lightMinutes': lightMinutes,
        if (remMinutes != null) 'remMinutes': remMinutes,
        if (awakeMinutes != null) 'awakeMinutes': awakeMinutes,
      };
}

class NormalizedWorkoutSample {
  const NormalizedWorkoutSample({
    required this.externalRecordId,
    required this.workoutType,
    required this.durationMinutes,
    required this.startedAt,
    required this.endedAt,
    this.distanceMeters,
    this.caloriesKcal,
    this.avgHeartRate,
  });

  final String externalRecordId;
  final String workoutType;
  final int durationMinutes;
  final double? distanceMeters;
  final double? caloriesKcal;
  final int? avgHeartRate;
  final DateTime startedAt;
  final DateTime endedAt;

  Map<String, dynamic> toJson() => {
        'externalRecordId': externalRecordId,
        'workoutType': workoutType,
        'durationMinutes': durationMinutes,
        if (distanceMeters != null) 'distanceMeters': distanceMeters,
        if (caloriesKcal != null) 'caloriesKcal': caloriesKcal,
        if (avgHeartRate != null) 'avgHeartRate': avgHeartRate,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'endedAt': endedAt.toUtc().toIso8601String(),
      };
}

/// Unified normalized payload emitted by any concrete WearableDataProvider.
class WearableSyncBatch {
  const WearableSyncBatch({
    required this.provenance,
    this.deviceId,
    this.activityRecords = const [],
    this.heartRateRecords = const [],
    this.sleepRecords = const [],
    this.workoutRecords = const [],
  });

  final DataProvenance provenance;
  final String? deviceId;
  final List<NormalizedActivitySample> activityRecords;
  final List<NormalizedHeartRateSample> heartRateRecords;
  final List<NormalizedSleepSample> sleepRecords;
  final List<NormalizedWorkoutSample> workoutRecords;

  int get totalCount =>
      activityRecords.length +
      heartRateRecords.length +
      sleepRecords.length +
      workoutRecords.length;

  bool get isEmpty => totalCount == 0;

  String get apiDataSource => switch (provenance) {
        DataProvenance.bleGatt => 'BLE_GATT',
        DataProvenance.healthConnect => 'HEALTH_CONNECT',
        DataProvenance.healthKit => 'HEALTHKIT',
        DataProvenance.manufacturerSdk => 'MANUFACTURER_SDK',
        DataProvenance.manual => 'MANUAL',
        DataProvenance.demo => 'DEMO',
      };

  Map<String, dynamic> toJson() => {
        if (deviceId != null && deviceId!.isNotEmpty) 'deviceId': deviceId,
        'dataSource': apiDataSource,
        'activityRecords': activityRecords.map((r) => r.toJson()).toList(),
        'heartRateRecords': heartRateRecords.map((r) => r.toJson()).toList(),
        'sleepRecords': sleepRecords.map((r) => r.toJson()).toList(),
        'workoutRecords': workoutRecords.map((r) => r.toJson()).toList(),
      };
}

class WearableSyncReport {
  const WearableSyncReport({
    required this.providerId,
    required this.provenance,
    required this.insertedCount,
    required this.skippedDuplicates,
    required this.syncedAt,
    this.wasQueuedOffline = false,
    this.message,
  });

  final String providerId;
  final DataProvenance provenance;
  final int insertedCount;
  final int skippedDuplicates;
  final DateTime syncedAt;
  final bool wasQueuedOffline;
  final String? message;
}

/// Abstract modular integration contract implemented by Android Health Connect,
/// Apple HealthKit, BLE GATT, and future manufacturer SDK adapters.
abstract interface class WearableDataProvider {
  String get providerId;

  String get displayName;

  DataProvenance get provenance;

  Set<WearableCapability> get supportedCapabilities;

  Future<bool> isAvailable();

  Future<WearablePermissionStatus> checkPermissions();

  Future<WearablePermissionStatus> requestPermissions();

  Future<WearableSyncBatch> readRecords(
    WearableSyncWindow window, {
    String? deviceId,
  });
}
