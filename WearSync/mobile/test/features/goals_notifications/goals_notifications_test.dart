import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/goals/data/goal_repository.dart';
import 'package:wearsync/features/goals/domain/goal_models.dart';
import 'package:wearsync/features/goals/presentation/goals_controller.dart';
import 'package:wearsync/features/goals/presentation/goals_screen.dart';
import 'package:wearsync/features/notifications/data/local_reminder_scheduler.dart';
import 'package:wearsync/features/notifications/data/notification_repository.dart';
import 'package:wearsync/features/notifications/domain/notification_models.dart';
import 'package:wearsync/features/notifications/presentation/notifications_controller.dart';
import 'package:wearsync/features/notifications/presentation/notifications_screen.dart';

class _FakeGoalsRepository implements GoalsRepository {
  _FakeGoalsRepository([List<ActivityGoalItem>? initial])
      : _goals = initial ?? [];

  final List<ActivityGoalItem> _goals;

  @override
  Future<ActivityGoalItem> createGoal(CreateGoalInput input) async {
    final created = ActivityGoalItem(
      id: 'goal-${_goals.length + 1}',
      goalType: input.goalType,
      targetValue: input.targetValue,
      period: input.period,
      isActive: true,
      currentValue: 0,
      progressRatio: 0,
      startsAt: DateTime.utc(2026, 12, 1),
    );
    _goals.insert(0, created);
    return created;
  }

  @override
  Future<void> deleteGoal(String goalId) async {
    _goals.removeWhere((g) => g.id == goalId);
  }

  @override
  Future<List<ActivityGoalItem>> listGoals() async => List.of(_goals);

  @override
  Future<ActivityGoalItem> updateGoal(
    String goalId,
    UpdateGoalInput input,
  ) async {
    final idx = _goals.indexWhere((g) => g.id == goalId);
    final old = _goals[idx];
    final next = ActivityGoalItem(
      id: old.id,
      goalType: old.goalType,
      targetValue: input.targetValue ?? old.targetValue,
      period: input.period ?? old.period,
      isActive: input.isActive ?? old.isActive,
      currentValue: old.currentValue,
      progressRatio: old.progressRatio,
      startsAt: old.startsAt,
      endsAt: old.endsAt,
    );
    _goals[idx] = next;
    return next;
  }
}

class _FakeNotificationsRepository implements NotificationsRepository {
  _FakeNotificationsRepository({
    List<AppNotificationItem>? items,
    NotificationPreferences? settings,
  })  : _items = items ?? [],
        _settings = settings ?? const NotificationPreferences();

  final List<AppNotificationItem> _items;
  NotificationPreferences _settings;

  @override
  Future<NotificationsFeedData> fetchNotifications({
    bool unreadOnly = false,
  }) async {
    final unread = _items.where((n) => !n.isRead).length;
    return NotificationsFeedData(
      unreadCount: unread,
      settings: _settings,
      notifications: List.of(_items),
    );
  }

  @override
  Future<void> markAllAsRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final idx = _items.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(isRead: true);
    }
  }

  @override
  Future<NotificationPreferences> updateSettings(
    NotificationPreferences settings,
  ) async {
    _settings = settings;
    return _settings;
  }
}

class _SpyReminderScheduler implements LocalReminderScheduler {
  NotificationPreferences? lastSynced;

  @override
  Future<void> cancelAllReminders() async {}

  @override
  Future<void> syncDailyReminder(NotificationPreferences preferences) async {
    lastSynced = preferences;
  }
}

void main() {
  group('Phase 17 Goals & Notifications UI', () {
    testWidgets('GoalsScreen creates a daily goal and updates progress list',
        (tester) async {
      final repo = _FakeGoalsRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [goalsRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const GoalsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Goals Configured Yet'), findsOneWidget);

      await tester.tap(find.text('Create First Goal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Goal'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Steps'), findsOneWidget);
      expect(find.textContaining('0 steps / 10000 steps (0%)'), findsOneWidget);
    });

    testWidgets(
      'NotificationsScreen syncs local scheduler, toggles preferences, and marks all read',
      (tester) async {
        final notifRepo = _FakeNotificationsRepository(
          items: [
            AppNotificationItem(
              id: 'n-1',
              category: AppNotificationCategory.goalProgress,
              title: 'Goal Created',
              body: 'Tracking daily target of 10000 steps.',
              isRead: false,
              createdAt: DateTime.utc(2026, 12, 1, 8, 0),
            ),
          ],
        );
        final scheduler = _SpyReminderScheduler();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              notificationsRepositoryProvider.overrideWithValue(notifRepo),
              localReminderSchedulerProvider.overrideWithValue(scheduler),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const NotificationsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(scheduler.lastSynced?.dailyReminderTime, '19:00');
        expect(find.text('1 unread'), findsOneWidget);
        expect(find.text('Goal Created'), findsOneWidget);

        await tester.tap(find.text('Mark All Read'));
        await tester.pumpAndSettle();
        expect(find.text('0 unread'), findsOneWidget);

        await tester.tap(find.text('Wearable Sync Alerts'));
        await tester.pumpAndSettle();
        expect(scheduler.lastSynced?.syncAlertsEnabled, false);
      },
    );
  });
}
