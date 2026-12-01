import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/notification_models.dart';

abstract interface class LocalReminderScheduler {
  Future<void> syncDailyReminder(NotificationPreferences preferences);
  Future<void> cancelAllReminders();
}

/// Manages local reminder schedules using flutter_local_notifications.
class FlutterLocalNotificationScheduler implements LocalReminderScheduler {
  FlutterLocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _dailyReminderNotificationId = 1001;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );
    _initialized = true;
  }

  @override
  Future<void> syncDailyReminder(NotificationPreferences preferences) async {
    try {
      await _ensureInitialized();
      await _plugin.cancel(_dailyReminderNotificationId);
      if (!preferences.dailyRemindersEnabled) {
        return;
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'wearsync_daily_reminders',
          'Daily Activity Reminders',
          channelDescription:
              'Scheduled reminders to check your activity progress or sync your wearable.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _plugin.periodicallyShow(
        _dailyReminderNotificationId,
        'WearSync Daily Reminder',
        'Daily check-in (${preferences.dailyReminderTime}): review your steps and sync your wearable.',
        RepeatInterval.daily,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Gracefully skip local platform scheduling in unsupported/headless environments.
    }
  }

  @override
  Future<void> cancelAllReminders() async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAll();
    } catch (_) {}
  }
}

class NoopLocalReminderScheduler implements LocalReminderScheduler {
  const NoopLocalReminderScheduler();

  @override
  Future<void> cancelAllReminders() async {}

  @override
  Future<void> syncDailyReminder(NotificationPreferences preferences) async {}
}
