import '../../../core/constants/app_constants.dart';
import '../../dashboard/domain/dashboard_models.dart';

enum HeartRateMeasurementContext {
  resting('RESTING', 'Resting'),
  active('ACTIVE', 'Active'),
  recovery('RECOVERY', 'Recovery'),
  unspecified('UNSPECIFIED', 'General');

  const HeartRateMeasurementContext(this.apiValue, this.displayLabel);
  final String apiValue;
  final String displayLabel;

  static HeartRateMeasurementContext fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'RESTING' => HeartRateMeasurementContext.resting,
      'ACTIVE' => HeartRateMeasurementContext.active,
      'RECOVERY' => HeartRateMeasurementContext.recovery,
      _ => HeartRateMeasurementContext.unspecified,
    };
  }
}

class HeartRateSampleItem {
  const HeartRateSampleItem({
    required this.id,
    required this.bpm,
    required this.context,
    required this.provenance,
    required this.measuredAt,
    this.isDemo = false,
  });

  final String id;
  final int bpm;
  final HeartRateMeasurementContext context;
  final DataProvenance provenance;
  final DateTime measuredAt;
  final bool isDemo;

  factory HeartRateSampleItem.fromJson(Map<String, dynamic> json) {
    final sourceStr = (json['dataSource'] ?? 'MANUAL').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    return HeartRateSampleItem(
      id: (json['id'] ?? '').toString(),
      bpm: (json['bpm'] as num?)?.toInt() ?? 0,
      context: HeartRateMeasurementContext.fromApi(
        (json['measurementContext'] ?? 'UNSPECIFIED').toString(),
      ),
      provenance: parseDataProvenance(sourceStr, isDemo: isDemo),
      measuredAt: DateTime.tryParse((json['measuredAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      isDemo: isDemo,
    );
  }
}

class HeartRateTrendSummary {
  const HeartRateTrendSummary({
    required this.days,
    required this.latestBpm,
    required this.minBpm,
    required this.maxBpm,
    required this.avgBpm,
    required this.restingAvgBpm,
    required this.provenance,
    required this.isDemo,
    required this.disclaimer,
    required this.records,
    this.isCachedOffline = false,
  });

  final int days;
  final int? latestBpm;
  final int? minBpm;
  final int? maxBpm;
  final int? avgBpm;
  final int? restingAvgBpm;
  final DataProvenance? provenance;
  final bool isDemo;
  final String disclaimer;
  final List<HeartRateSampleItem> records;
  final bool isCachedOffline;

  bool get isEmpty => records.isEmpty;

  factory HeartRateTrendSummary.fromApiJson(
    Map<String, dynamic> json, {
    bool isCachedOffline = false,
  }) {
    final rawSource = (json['primarySource'] ?? 'NONE').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    final rawRecords = json['records'] as List<dynamic>? ?? const [];

    return HeartRateTrendSummary(
      days: (json['days'] as num?)?.toInt() ?? 7,
      latestBpm: (json['latestBpm'] as num?)?.toInt(),
      minBpm: (json['minBpm'] as num?)?.toInt(),
      maxBpm: (json['maxBpm'] as num?)?.toInt(),
      avgBpm: (json['avgBpm'] as num?)?.toInt(),
      restingAvgBpm: (json['restingAvgBpm'] as num?)?.toInt(),
      provenance: rawSource == 'NONE'
          ? null
          : parseDataProvenance(rawSource, isDemo: isDemo),
      isDemo: isDemo,
      disclaimer:
          (json['disclaimer'] ?? AppConstants.healthDisclaimer).toString(),
      records: rawRecords
          .whereType<Map<String, dynamic>>()
          .map(HeartRateSampleItem.fromJson)
          .toList(),
      isCachedOffline: isCachedOffline,
    );
  }

  /// Clearly marked sample preview data. Never stored or shown as real sensor telemetry.
  factory HeartRateTrendSummary.demoSample(int days) {
    final now = DateTime.now().toUtc();
    const bpms = [62, 66, 74, 96, 71, 64, 68];
    const contexts = [
      HeartRateMeasurementContext.resting,
      HeartRateMeasurementContext.unspecified,
      HeartRateMeasurementContext.active,
      HeartRateMeasurementContext.active,
      HeartRateMeasurementContext.recovery,
      HeartRateMeasurementContext.resting,
      HeartRateMeasurementContext.resting,
    ];

    final samples = List.generate(bpms.length, (i) {
      return HeartRateSampleItem(
        id: 'demo-hr-$i',
        bpm: bpms[i],
        context: contexts[i],
        provenance: DataProvenance.demo,
        measuredAt: now.subtract(Duration(hours: (bpms.length - i) * 6)),
        isDemo: true,
      );
    }).reversed.toList();

    return HeartRateTrendSummary(
      days: days,
      latestBpm: 68,
      minBpm: 62,
      maxBpm: 96,
      avgBpm: 72,
      restingAvgBpm: 65,
      provenance: DataProvenance.demo,
      isDemo: true,
      disclaimer: AppConstants.healthDisclaimer,
      records: samples,
    );
  }
}

class CreateManualHeartRateInput {
  const CreateManualHeartRateInput({
    required this.bpm,
    required this.context,
    required this.measuredAt,
  });

  final int bpm;
  final HeartRateMeasurementContext context;
  final DateTime measuredAt;

  Map<String, dynamic> toJson() => {
        'bpm': bpm,
        'measurementContext': context.apiValue,
        'measuredAt': measuredAt.toUtc().toIso8601String(),
      };
}

class SleepNightRecord {
  const SleepNightRecord({
    required this.id,
    required this.sleepStartAt,
    required this.sleepEndAt,
    required this.durationMinutes,
    required this.provenance,
    this.deepMinutes,
    this.lightMinutes,
    this.remMinutes,
    this.awakeMinutes,
    this.isDemo = false,
  });

  final String id;
  final DateTime sleepStartAt;
  final DateTime sleepEndAt;
  final int durationMinutes;
  final int? deepMinutes;
  final int? lightMinutes;
  final int? remMinutes;
  final int? awakeMinutes;
  final DataProvenance provenance;
  final bool isDemo;

  bool get hasStages =>
      deepMinutes != null ||
      lightMinutes != null ||
      remMinutes != null ||
      awakeMinutes != null;

  String get formattedDuration {
    final hours = durationMinutes ~/ 60;
    final mins = durationMinutes % 60;
    return '${hours}h ${mins.toString().padLeft(2, '0')}m';
  }

  factory SleepNightRecord.fromJson(Map<String, dynamic> json) {
    final sourceStr = (json['dataSource'] ?? 'MANUAL').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    return SleepNightRecord(
      id: (json['id'] ?? '').toString(),
      sleepStartAt:
          DateTime.tryParse((json['sleepStartAt'] ?? '').toString()) ??
              DateTime.now().toUtc(),
      sleepEndAt: DateTime.tryParse((json['sleepEndAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      deepMinutes: (json['deepMinutes'] as num?)?.toInt(),
      lightMinutes: (json['lightMinutes'] as num?)?.toInt(),
      remMinutes: (json['remMinutes'] as num?)?.toInt(),
      awakeMinutes: (json['awakeMinutes'] as num?)?.toInt(),
      provenance: parseDataProvenance(sourceStr, isDemo: isDemo),
      isDemo: isDemo,
    );
  }
}

class SleepTrendSummary {
  const SleepTrendSummary({
    required this.days,
    required this.totalNights,
    required this.avgDurationMinutes,
    required this.provenance,
    required this.isDemo,
    required this.disclaimer,
    required this.nights,
    this.isCachedOffline = false,
  });

  final int days;
  final int totalNights;
  final int avgDurationMinutes;
  final DataProvenance? provenance;
  final bool isDemo;
  final String disclaimer;
  final List<SleepNightRecord> nights;
  final bool isCachedOffline;

  bool get isEmpty => nights.isEmpty;

  String get formattedAverageDuration {
    final hours = avgDurationMinutes ~/ 60;
    final mins = avgDurationMinutes % 60;
    return '${hours}h ${mins.toString().padLeft(2, '0')}m';
  }

  factory SleepTrendSummary.fromApiJson(
    Map<String, dynamic> json, {
    bool isCachedOffline = false,
  }) {
    final rawSource = (json['primarySource'] ?? 'NONE').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    final rawNights = json['nights'] as List<dynamic>? ?? const [];

    return SleepTrendSummary(
      days: (json['days'] as num?)?.toInt() ?? 7,
      totalNights: (json['totalNights'] as num?)?.toInt() ?? 0,
      avgDurationMinutes: (json['avgDurationMinutes'] as num?)?.toInt() ?? 0,
      provenance: rawSource == 'NONE'
          ? null
          : parseDataProvenance(rawSource, isDemo: isDemo),
      isDemo: isDemo,
      disclaimer:
          (json['disclaimer'] ?? AppConstants.healthDisclaimer).toString(),
      nights: rawNights
          .whereType<Map<String, dynamic>>()
          .map(SleepNightRecord.fromJson)
          .toList(),
      isCachedOffline: isCachedOffline,
    );
  }

  /// Clearly marked sample preview data. Never stored or shown as real sensor telemetry.
  factory SleepTrendSummary.demoSample(int days) {
    final now = DateTime.now().toUtc();
    const durations = [445, 410, 465, 430, 450];
    final nights = List.generate(durations.length, (i) {
      final total = durations[i];
      final end = DateTime.utc(now.year, now.month, now.day, 6, 45)
          .subtract(Duration(days: i));
      final start = end.subtract(Duration(minutes: total));
      return SleepNightRecord(
        id: 'demo-sleep-$i',
        sleepStartAt: start,
        sleepEndAt: end,
        durationMinutes: total,
        deepMinutes: (total * 0.21).round(),
        lightMinutes: (total * 0.52).round(),
        remMinutes: (total * 0.22).round(),
        awakeMinutes: (total * 0.05).round(),
        provenance: DataProvenance.demo,
        isDemo: true,
      );
    });

    final avg =
        (durations.reduce((a, b) => a + b) / durations.length).round();

    return SleepTrendSummary(
      days: days,
      totalNights: nights.length,
      avgDurationMinutes: avg,
      provenance: DataProvenance.demo,
      isDemo: true,
      disclaimer: AppConstants.healthDisclaimer,
      nights: nights,
    );
  }
}

class CreateManualSleepInput {
  const CreateManualSleepInput({
    required this.sleepStartAt,
    required this.sleepEndAt,
    this.deepMinutes,
    this.lightMinutes,
    this.remMinutes,
    this.awakeMinutes,
  });

  final DateTime sleepStartAt;
  final DateTime sleepEndAt;
  final int? deepMinutes;
  final int? lightMinutes;
  final int? remMinutes;
  final int? awakeMinutes;

  Map<String, dynamic> toJson() => {
        'sleepStartAt': sleepStartAt.toUtc().toIso8601String(),
        'sleepEndAt': sleepEndAt.toUtc().toIso8601String(),
        if (deepMinutes != null) 'deepMinutes': deepMinutes,
        if (lightMinutes != null) 'lightMinutes': lightMinutes,
        if (remMinutes != null) 'remMinutes': remMinutes,
        if (awakeMinutes != null) 'awakeMinutes': awakeMinutes,
      };
}
