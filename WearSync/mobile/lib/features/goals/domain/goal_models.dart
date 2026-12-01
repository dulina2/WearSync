enum ActivityGoalType {
  steps('STEPS', 'Steps', 'steps'),
  activeMinutes('ACTIVE_MINUTES', 'Active Minutes', 'min'),
  distanceMeters('DISTANCE_METERS', 'Distance', 'm'),
  sleepMinutes('SLEEP_MINUTES', 'Sleep Duration', 'min');

  const ActivityGoalType(this.apiValue, this.displayLabel, this.unitLabel);
  final String apiValue;
  final String displayLabel;
  final String unitLabel;

  static ActivityGoalType fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'ACTIVE_MINUTES' => ActivityGoalType.activeMinutes,
      'DISTANCE_METERS' => ActivityGoalType.distanceMeters,
      'SLEEP_MINUTES' => ActivityGoalType.sleepMinutes,
      _ => ActivityGoalType.steps,
    };
  }
}

enum ActivityGoalPeriod {
  daily('DAILY', 'Daily'),
  weekly('WEEKLY', 'Weekly');

  const ActivityGoalPeriod(this.apiValue, this.displayLabel);
  final String apiValue;
  final String displayLabel;

  static ActivityGoalPeriod fromApi(String raw) {
    return raw.toUpperCase() == 'WEEKLY'
        ? ActivityGoalPeriod.weekly
        : ActivityGoalPeriod.daily;
  }
}

class ActivityGoalItem {
  const ActivityGoalItem({
    required this.id,
    required this.goalType,
    required this.targetValue,
    required this.period,
    required this.isActive,
    required this.currentValue,
    required this.progressRatio,
    required this.startsAt,
    this.endsAt,
  });

  final String id;
  final ActivityGoalType goalType;
  final int targetValue;
  final ActivityGoalPeriod period;
  final bool isActive;
  final int currentValue;
  final double progressRatio;
  final DateTime startsAt;
  final DateTime? endsAt;

  int get progressPercent => (progressRatio * 100).round().clamp(0, 100);

  String formatValue(int value) {
    if (goalType == ActivityGoalType.distanceMeters && value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)} km';
    }
    if (goalType == ActivityGoalType.sleepMinutes) {
      final h = value ~/ 60;
      final m = value % 60;
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }
    return '$value ${goalType.unitLabel}';
  }

  factory ActivityGoalItem.fromJson(Map<String, dynamic> json) {
    return ActivityGoalItem(
      id: (json['id'] ?? '').toString(),
      goalType: ActivityGoalType.fromApi((json['goalType'] ?? 'STEPS').toString()),
      targetValue: (json['targetValue'] as num?)?.toInt() ?? 10000,
      period: ActivityGoalPeriod.fromApi((json['period'] ?? 'DAILY').toString()),
      isActive: (json['isActive'] ?? true) as bool,
      currentValue: (json['currentValue'] as num?)?.toInt() ?? 0,
      progressRatio: (json['progressRatio'] as num?)?.toDouble() ?? 0.0,
      startsAt: DateTime.tryParse((json['startsAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      endsAt: json['endsAt'] != null
          ? DateTime.tryParse(json['endsAt'].toString())
          : null,
    );
  }
}

class CreateGoalInput {
  const CreateGoalInput({
    required this.goalType,
    required this.targetValue,
    required this.period,
  });

  final ActivityGoalType goalType;
  final int targetValue;
  final ActivityGoalPeriod period;

  Map<String, dynamic> toJson() => {
        'goalType': goalType.apiValue,
        'targetValue': targetValue,
        'period': period.apiValue,
      };
}

class UpdateGoalInput {
  const UpdateGoalInput({
    this.targetValue,
    this.period,
    this.isActive,
  });

  final int? targetValue;
  final ActivityGoalPeriod? period;
  final bool? isActive;

  Map<String, dynamic> toJson() => {
        if (targetValue != null) 'targetValue': targetValue,
        if (period != null) 'period': period!.apiValue,
        if (isActive != null) 'isActive': isActive,
      };
}
