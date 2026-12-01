import '../../../core/constants/app_constants.dart';
import '../../dashboard/domain/dashboard_models.dart';

class ActivityRecordItem {
  const ActivityRecordItem({
    required this.id,
    required this.steps,
    required this.distanceMeters,
    required this.activeMinutes,
    required this.provenance,
    required this.recordedStartAt,
    required this.recordedEndAt,
    this.caloriesKcal,
    this.isDemo = false,
  });

  final String id;
  final int steps;
  final double distanceMeters;
  final int activeMinutes;
  final double? caloriesKcal;
  final DataProvenance provenance;
  final bool isDemo;
  final DateTime recordedStartAt;
  final DateTime recordedEndAt;

  factory ActivityRecordItem.fromJson(Map<String, dynamic> json) {
    final sourceStr = (json['dataSource'] ?? 'MANUAL').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    return ActivityRecordItem(
      id: (json['id'] ?? '').toString(),
      steps: (json['steps'] as num?)?.toInt() ?? 0,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble() ?? 0,
      activeMinutes: (json['activeMinutes'] as num?)?.toInt() ?? 0,
      caloriesKcal: (json['caloriesKcal'] as num?)?.toDouble(),
      provenance: parseDataProvenance(sourceStr, isDemo: isDemo),
      isDemo: isDemo,
      recordedStartAt: DateTime.tryParse(
            (json['recordedStartAt'] ?? '').toString(),
          ) ??
          DateTime.now().toUtc(),
      recordedEndAt: DateTime.tryParse(
            (json['recordedEndAt'] ?? '').toString(),
          ) ??
          DateTime.now().toUtc(),
    );
  }
}

class WorkoutRecordItem {
  const WorkoutRecordItem({
    required this.id,
    required this.workoutType,
    required this.durationMinutes,
    required this.provenance,
    required this.startedAt,
    required this.endedAt,
    this.distanceMeters,
    this.caloriesKcal,
    this.avgHeartRate,
    this.isDemo = false,
  });

  final String id;
  final String workoutType;
  final int durationMinutes;
  final double? distanceMeters;
  final double? caloriesKcal;
  final int? avgHeartRate;
  final DataProvenance provenance;
  final bool isDemo;
  final DateTime startedAt;
  final DateTime endedAt;

  factory WorkoutRecordItem.fromJson(Map<String, dynamic> json) {
    final sourceStr = (json['dataSource'] ?? 'MANUAL').toString();
    final isDemo = (json['isDemo'] ?? false) as bool;
    return WorkoutRecordItem(
      id: (json['id'] ?? '').toString(),
      workoutType: (json['workoutType'] ?? 'Activity').toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      caloriesKcal: (json['caloriesKcal'] as num?)?.toDouble(),
      avgHeartRate: (json['avgHeartRate'] as num?)?.toInt(),
      provenance: parseDataProvenance(sourceStr, isDemo: isDemo),
      isDemo: isDemo,
      startedAt: DateTime.tryParse((json['startedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      endedAt: DateTime.tryParse((json['endedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

class ActivityPagination {
  const ActivityPagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory ActivityPagination.fromJson(Map<String, dynamic> json) {
    return ActivityPagination(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 20,
      total: (json['total'] as num?)?.toInt() ?? 0,
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    );
  }
}

class ActivityHistoryPage {
  const ActivityHistoryPage({
    required this.records,
    required this.workouts,
    required this.pagination,
    this.isCachedOffline = false,
  });

  final List<ActivityRecordItem> records;
  final List<WorkoutRecordItem> workouts;
  final ActivityPagination pagination;
  final bool isCachedOffline;
}

enum ActivityDateRangeFilter {
  last7Days('Last 7 Days'),
  last30Days('Last 30 Days'),
  allTime('All Time');

  const ActivityDateRangeFilter(this.label);
  final String label;
}

class CreateManualActivityInput {
  const CreateManualActivityInput({
    required this.steps,
    required this.distanceMeters,
    required this.activeMinutes,
    required this.recordedStartAt,
    required this.recordedEndAt,
    this.caloriesKcal,
  });

  final int steps;
  final double distanceMeters;
  final int activeMinutes;
  final double? caloriesKcal;
  final DateTime recordedStartAt;
  final DateTime recordedEndAt;

  Map<String, dynamic> toJson() => {
        'steps': steps,
        'distanceMeters': distanceMeters,
        'activeMinutes': activeMinutes,
        if (caloriesKcal != null) 'caloriesKcal': caloriesKcal,
        'recordedStartAt': recordedStartAt.toUtc().toIso8601String(),
        'recordedEndAt': recordedEndAt.toUtc().toIso8601String(),
      };
}

class CreateManualWorkoutInput {
  const CreateManualWorkoutInput({
    required this.workoutType,
    required this.durationMinutes,
    required this.startedAt,
    required this.endedAt,
    this.distanceMeters,
    this.caloriesKcal,
    this.avgHeartRate,
  });

  final String workoutType;
  final int durationMinutes;
  final double? distanceMeters;
  final double? caloriesKcal;
  final int? avgHeartRate;
  final DateTime startedAt;
  final DateTime endedAt;

  Map<String, dynamic> toJson() => {
        'workoutType': workoutType,
        'durationMinutes': durationMinutes,
        if (distanceMeters != null) 'distanceMeters': distanceMeters,
        if (caloriesKcal != null) 'caloriesKcal': caloriesKcal,
        if (avgHeartRate != null) 'avgHeartRate': avgHeartRate,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'endedAt': endedAt.toUtc().toIso8601String(),
      };
}
