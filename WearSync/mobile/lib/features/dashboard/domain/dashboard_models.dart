import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/wearsync_weekly_chart.dart';

enum DashboardTimeframe {
  today('Today'),
  yesterday('Yesterday'),
  weekly('Weekly'),
  monthly('Monthly');

  const DashboardTimeframe(this.label);
  final String label;
}

class DashboardDeviceSummary {
  const DashboardDeviceSummary({
    required this.name,
    required this.statusLabel,
    this.batteryLevel,
    this.lastSyncedLabel,
    this.isDemo = false,
  });

  final String name;
  final String statusLabel;
  final int? batteryLevel;
  final String? lastSyncedLabel;
  final bool isDemo;
}

class RecentActivityEntry {
  const RecentActivityEntry({
    required this.id,
    required this.steps,
    required this.distanceMeters,
    required this.activeMinutes,
    required this.provenance,
    required this.recordedStartAt,
    this.isDemo = false,
  });

  final String id;
  final int steps;
  final double distanceMeters;
  final int activeMinutes;
  final DataProvenance provenance;
  final DateTime recordedStartAt;
  final bool isDemo;

  factory RecentActivityEntry.fromJson(Map<String, dynamic> json) {
    final sourceStr = (json['dataSource'] ?? 'MANUAL').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    return RecentActivityEntry(
      id: (json['id'] ?? '').toString(),
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
      activeMinutes: (json['activeMinutes'] as num?)?.toInt() ?? 0,
      provenance: parseDataProvenance(sourceStr, isDemo: isDemo),
      recordedStartAt: DateTime.tryParse(
            (json['recordedStartAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      isDemo: isDemo,
    );
  }
}

class DashboardSummary {
  const DashboardSummary({
    required this.timeframe,
    required this.totalSteps,
    required this.totalDistanceMeters,
    required this.totalActiveMinutes,
    required this.dailyStepGoal,
    required this.provenance,
    required this.isDemo,
    required this.series,
    required this.recentRecords,
    this.connectedDevice,
    this.lastSyncedLabel,
    this.isCachedOffline = false,
  });

  final DashboardTimeframe timeframe;
  final int totalSteps;
  final double totalDistanceMeters;
  final int totalActiveMinutes;
  final int dailyStepGoal;
  final DataProvenance provenance;
  final bool isDemo;
  final List<DailyChartPoint> series;
  final List<RecentActivityEntry> recentRecords;
  final DashboardDeviceSummary? connectedDevice;
  final String? lastSyncedLabel;
  final bool isCachedOffline;

  double get stepGoalProgress {
    final target = switch (timeframe) {
      DashboardTimeframe.today || DashboardTimeframe.yesterday => dailyStepGoal,
      DashboardTimeframe.weekly => dailyStepGoal * 7,
      DashboardTimeframe.monthly => dailyStepGoal * 30,
    };
    if (target <= 0) return 0;
    return (totalSteps / target).clamp(0.0, 1.0);
  }

  bool get isEmpty => totalSteps == 0 && recentRecords.isEmpty;

  DashboardSummary copyWith({bool? isCachedOffline}) {
    return DashboardSummary(
      timeframe: timeframe,
      totalSteps: totalSteps,
      totalDistanceMeters: totalDistanceMeters,
      totalActiveMinutes: totalActiveMinutes,
      dailyStepGoal: dailyStepGoal,
      provenance: provenance,
      isDemo: isDemo,
      series: series,
      recentRecords: recentRecords,
      connectedDevice: connectedDevice,
      lastSyncedLabel: lastSyncedLabel,
      isCachedOffline: isCachedOffline ?? this.isCachedOffline,
    );
  }

  factory DashboardSummary.fromApiJson(
    Map<String, dynamic> json,
    DashboardTimeframe timeframe,
  ) {
    final rawSeries = (json['series'] as List<dynamic>? ?? []);
    final rawRecent = (json['recentRecords'] as List<dynamic>? ?? []);
    final isDemo = (json['isDemo'] ?? false) as bool;
    final primarySource = (json['primarySource'] ?? 'MANUAL').toString();

    return DashboardSummary(
      timeframe: timeframe,
      totalSteps: (json['totalSteps'] as num?)?.toInt() ?? 0,
      totalDistanceMeters: (json['totalDistanceMeters'] as num?)?.toDouble() ?? 0,
      totalActiveMinutes: (json['totalActiveMinutes'] as num?)?.toInt() ?? 0,
      dailyStepGoal: (json['dailyStepGoal'] as num?)?.toInt() ?? 10000,
      provenance: parseDataProvenance(primarySource, isDemo: isDemo),
      isDemo: isDemo,
      series: rawSeries.map((item) {
        final map = item as Map<String, dynamic>;
        return DailyChartPoint(
          dayLabel: (map['label'] ?? '').toString(),
          value: ((map['steps'] as num?)?.toDouble() ?? 0),
        );
      }).toList(),
      recentRecords: rawRecent
          .map((e) => RecentActivityEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastSyncedLabel: 'Synced from WearSync API',
    );
  }

  /// Clearly marked sample preview data. Never presented as real telemetry.
  factory DashboardSummary.demoSample(DashboardTimeframe timeframe) {
    final now = DateTime.now();
    final multiplier = switch (timeframe) {
      DashboardTimeframe.today => 1,
      DashboardTimeframe.yesterday => 1,
      DashboardTimeframe.weekly => 7,
      DashboardTimeframe.monthly => 30,
    };

    final steps = switch (timeframe) {
      DashboardTimeframe.today => 7420,
      DashboardTimeframe.yesterday => 9180,
      DashboardTimeframe.weekly => 57420,
      DashboardTimeframe.monthly => 246300,
    };

    return DashboardSummary(
      timeframe: timeframe,
      totalSteps: steps,
      totalDistanceMeters: steps * 0.75,
      totalActiveMinutes: 48 * multiplier,
      dailyStepGoal: 10000,
      provenance: DataProvenance.demo,
      isDemo: true,
      connectedDevice: const DashboardDeviceSummary(
        name: 'WearSync Demo Watch',
        statusLabel: 'Demo Preview',
        batteryLevel: 84,
        lastSyncedLabel: 'Sample Data Only',
        isDemo: true,
      ),
      lastSyncedLabel: 'Sample Preview',
      series: const [
        DailyChartPoint(dayLabel: 'M', value: 6850),
        DailyChartPoint(dayLabel: 'T', value: 8420),
        DailyChartPoint(dayLabel: 'W', value: 9610),
        DailyChartPoint(dayLabel: 'T', value: 7290),
        DailyChartPoint(dayLabel: 'F', value: 8840),
        DailyChartPoint(dayLabel: 'S', value: 9180),
        DailyChartPoint(dayLabel: 'S', value: 7420),
      ],
      recentRecords: [
        RecentActivityEntry(
          id: 'demo-1',
          steps: 4120,
          distanceMeters: 3090,
          activeMinutes: 28,
          provenance: DataProvenance.demo,
          recordedStartAt: now.subtract(const Duration(hours: 3)),
          isDemo: true,
        ),
        RecentActivityEntry(
          id: 'demo-2',
          steps: 3300,
          distanceMeters: 2475,
          activeMinutes: 20,
          provenance: DataProvenance.demo,
          recordedStartAt: now.subtract(const Duration(hours: 1)),
          isDemo: true,
        ),
      ],
    );
  }
}

DataProvenance parseDataProvenance(String raw, {bool isDemo = false}) {
  if (isDemo || raw == 'DEMO') return DataProvenance.demo;
  return switch (raw) {
    'BLE_GATT' => DataProvenance.bleGatt,
    'HEALTH_CONNECT' => DataProvenance.healthConnect,
    'HEALTHKIT' => DataProvenance.healthKit,
    'MANUFACTURER_SDK' => DataProvenance.manufacturerSdk,
    _ => DataProvenance.manual,
  };
}
