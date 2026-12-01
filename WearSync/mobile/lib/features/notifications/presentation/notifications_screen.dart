import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/notification_models.dart';
import 'notifications_controller.dart';

/// Phase 17 Notifications History & Reminder Preferences Screen.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notifsAsync = ref.watch(notificationsControllerProvider);
    final controller = ref.read(notificationsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if ((notifsAsync.valueOrNull?.unreadCount ?? 0) > 0)
            TextButton(
              onPressed: () async {
                try {
                  await controller.markAllAsRead();
                } catch (e) {
                  if (context.mounted) {
                    WearSyncFeedback.showError(
                      context,
                      e is AppFailure
                          ? e.message
                          : 'Unable to mark notifications read.',
                    );
                  }
                }
              },
              child: const Text('Mark All Read'),
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: notifsAsync.when(
            loading: () => ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: const [
                WearSyncSkeleton(height: 180),
                SizedBox(height: AppSpacing.md),
                WearSyncSkeleton(height: 96),
                SizedBox(height: AppSpacing.sm),
                WearSyncSkeleton(height: 96),
              ],
            ),
            error: (err, _) => ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                WearSyncErrorView(
                  title: 'Unable to Load Notifications',
                  message: err is AppFailure ? err.message : err.toString(),
                  onRetry: controller.refresh,
                ),
              ],
            ),
            data: (feed) {
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                children: [
                  _ReminderPreferencesCard(
                    preferences: feed.settings,
                    onUpdate: (next) async {
                      try {
                        await controller.updatePreferences(next);
                        if (context.mounted) {
                          WearSyncFeedback.showSuccess(
                            context,
                            'Notification preferences updated.',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          WearSyncFeedback.showError(
                            context,
                            e is AppFailure
                                ? e.message
                                : 'Unable to save preferences.',
                          );
                        }
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Recent Alerts',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${feed.unreadCount} unread',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (feed.notifications.isEmpty)
                    const WearSyncEmptyView(
                      icon: Icons.notifications_none_outlined,
                      title: 'No Notifications Yet',
                      message:
                          'Goal progress updates, wearable sync alerts, and daily reminders will appear here.',
                    )
                  else
                    for (final item in feed.notifications) ...[
                      WearSyncCard(
                        onTap: item.isRead
                            ? null
                            : () => controller.markAsRead(item.id),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(top: 6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: item.isRead
                                    ? Colors.transparent
                                    : theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: theme.textTheme.titleSmall,
                                        ),
                                      ),
                                      Text(
                                        DateFormat('MMM d, HH:mm')
                                            .format(item.createdAt.toLocal()),
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.body,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.category.displayLabel,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReminderPreferencesCard extends StatelessWidget {
  const _ReminderPreferencesCard({
    required this.preferences,
    required this.onUpdate,
  });

  final NotificationPreferences preferences;
  final ValueChanged<NotificationPreferences> onUpdate;

  Future<void> _pickTime(BuildContext context) async {
    final parts = preferences.dailyReminderTime.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 19,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    onUpdate(preferences.copyWith(dailyReminderTime: formatted));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return WearSyncCard(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Text(
              'Reminder & Alert Preferences',
              style: theme.textTheme.titleMedium,
            ),
          ),
          SwitchListTile(
            title: const Text('Daily Activity Reminder'),
            subtitle: Text('Scheduled at ${preferences.dailyReminderTime}'),
            value: preferences.dailyRemindersEnabled,
            onChanged: (val) => onUpdate(
              preferences.copyWith(dailyRemindersEnabled: val),
            ),
          ),
          if (preferences.dailyRemindersEnabled)
            ListTile(
              dense: true,
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Reminder Time'),
              trailing: Text(
                preferences.dailyReminderTime,
                style: theme.textTheme.titleSmall,
              ),
              onTap: () => _pickTime(context),
            ),
          SwitchListTile(
            title: const Text('Goal Progress Alerts'),
            value: preferences.goalAlertsEnabled,
            onChanged: (val) => onUpdate(
              preferences.copyWith(goalAlertsEnabled: val),
            ),
          ),
          SwitchListTile(
            title: const Text('Wearable Sync Alerts'),
            value: preferences.syncAlertsEnabled,
            onChanged: (val) => onUpdate(
              preferences.copyWith(syncAlertsEnabled: val),
            ),
          ),
          SwitchListTile(
            title: const Text('Weekly Summary Digest'),
            value: preferences.weeklySummaryEnabled,
            onChanged: (val) => onUpdate(
              preferences.copyWith(weeklySummaryEnabled: val),
            ),
          ),
        ],
      ),
    );
  }
}
