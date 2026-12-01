enum AppNotificationCategory {
  goalProgress('GOAL_PROGRESS', 'Goal Progress'),
  goalCompleted('GOAL_COMPLETED', 'Goal Completed'),
  deviceSync('DEVICE_SYNC', 'Device Sync'),
  deviceConnection('DEVICE_CONNECTION', 'Connection'),
  weeklySummary('WEEKLY_SUMMARY', 'Weekly Summary'),
  reminder('REMINDER', 'Reminder');

  const AppNotificationCategory(this.apiValue, this.displayLabel);
  final String apiValue;
  final String displayLabel;

  static AppNotificationCategory fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'GOAL_COMPLETED' => AppNotificationCategory.goalCompleted,
      'DEVICE_SYNC' => AppNotificationCategory.deviceSync,
      'DEVICE_CONNECTION' => AppNotificationCategory.deviceConnection,
      'WEEKLY_SUMMARY' => AppNotificationCategory.weeklySummary,
      'REMINDER' => AppNotificationCategory.reminder,
      _ => AppNotificationCategory.goalProgress,
    };
  }
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final AppNotificationCategory category;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      category: category,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    return AppNotificationItem(
      id: (json['id'] ?? '').toString(),
      category: AppNotificationCategory.fromApi(
        (json['category'] ?? 'REMINDER').toString(),
      ),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      isRead: (json['isRead'] ?? false) as bool,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

class NotificationPreferences {
  const NotificationPreferences({
    this.dailyRemindersEnabled = true,
    this.dailyReminderTime = '19:00',
    this.goalAlertsEnabled = true,
    this.syncAlertsEnabled = true,
    this.weeklySummaryEnabled = true,
  });

  final bool dailyRemindersEnabled;
  final String dailyReminderTime;
  final bool goalAlertsEnabled;
  final bool syncAlertsEnabled;
  final bool weeklySummaryEnabled;

  NotificationPreferences copyWith({
    bool? dailyRemindersEnabled,
    String? dailyReminderTime,
    bool? goalAlertsEnabled,
    bool? syncAlertsEnabled,
    bool? weeklySummaryEnabled,
  }) {
    return NotificationPreferences(
      dailyRemindersEnabled:
          dailyRemindersEnabled ?? this.dailyRemindersEnabled,
      dailyReminderTime: dailyReminderTime ?? this.dailyReminderTime,
      goalAlertsEnabled: goalAlertsEnabled ?? this.goalAlertsEnabled,
      syncAlertsEnabled: syncAlertsEnabled ?? this.syncAlertsEnabled,
      weeklySummaryEnabled: weeklySummaryEnabled ?? this.weeklySummaryEnabled,
    );
  }

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      dailyRemindersEnabled: (json['dailyRemindersEnabled'] ?? true) as bool,
      dailyReminderTime: (json['dailyReminderTime'] ?? '19:00').toString(),
      goalAlertsEnabled: (json['goalAlertsEnabled'] ?? true) as bool,
      syncAlertsEnabled: (json['syncAlertsEnabled'] ?? true) as bool,
      weeklySummaryEnabled: (json['weeklySummaryEnabled'] ?? true) as bool,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyRemindersEnabled': dailyRemindersEnabled,
        'dailyReminderTime': dailyReminderTime,
        'goalAlertsEnabled': goalAlertsEnabled,
        'syncAlertsEnabled': syncAlertsEnabled,
        'weeklySummaryEnabled': weeklySummaryEnabled,
      };
}

class NotificationsFeedData {
  const NotificationsFeedData({
    required this.unreadCount,
    required this.settings,
    required this.notifications,
  });

  final int unreadCount;
  final NotificationPreferences settings;
  final List<AppNotificationItem> notifications;
}
