import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/local_reminder_scheduler.dart';
import '../data/notification_repository.dart';
import '../domain/notification_models.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return RemoteNotificationsRepository(ref.watch(apiClientProvider));
});

final localReminderSchedulerProvider = Provider<LocalReminderScheduler>((ref) {
  return FlutterLocalNotificationScheduler();
});

class NotificationsController extends AsyncNotifier<NotificationsFeedData> {
  @override
  Future<NotificationsFeedData> build() async {
    final feed =
        await ref.read(notificationsRepositoryProvider).fetchNotifications();
    await ref
        .read(localReminderSchedulerProvider)
        .syncDailyReminder(feed.settings);
    return feed;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final feed =
          await ref.read(notificationsRepositoryProvider).fetchNotifications();
      await ref
          .read(localReminderSchedulerProvider)
          .syncDailyReminder(feed.settings);
      return feed;
    });
  }

  Future<void> markAsRead(String notificationId) async {
    await ref
        .read(notificationsRepositoryProvider)
        .markAsRead(notificationId);
    final current = state.valueOrNull;
    if (current != null) {
      final updated = current.notifications
          .map((n) => n.id == notificationId ? n.copyWith(isRead: true) : n)
          .toList();
      final unread = updated.where((n) => !n.isRead).length;
      state = AsyncData(
        NotificationsFeedData(
          unreadCount: unread,
          settings: current.settings,
          notifications: updated,
        ),
      );
    }
  }

  Future<void> markAllAsRead() async {
    await ref.read(notificationsRepositoryProvider).markAllAsRead();
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(
        NotificationsFeedData(
          unreadCount: 0,
          settings: current.settings,
          notifications:
              current.notifications.map((n) => n.copyWith(isRead: true)).toList(),
        ),
      );
    }
  }

  Future<void> updatePreferences(NotificationPreferences updated) async {
    final saved = await ref
        .read(notificationsRepositoryProvider)
        .updateSettings(updated);
    await ref.read(localReminderSchedulerProvider).syncDailyReminder(saved);
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(
        NotificationsFeedData(
          unreadCount: current.unreadCount,
          settings: saved,
          notifications: current.notifications,
        ),
      );
    } else {
      await refresh();
    }
  }
}

final notificationsControllerProvider =
    AsyncNotifierProvider<NotificationsController, NotificationsFeedData>(
  NotificationsController.new,
);
