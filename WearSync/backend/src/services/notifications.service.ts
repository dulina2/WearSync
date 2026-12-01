import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';

export interface NotificationSettingsInput {
  dailyRemindersEnabled?: boolean;
  dailyReminderTime?: string;
  goalAlertsEnabled?: boolean;
  syncAlertsEnabled?: boolean;
  weeklySummaryEnabled?: boolean;
}

export const notificationsService = {
  async listNotifications(
    userId: string,
    options: { unreadOnly?: boolean; limit: number },
  ) {
    const [items, unreadCount, settings] = await Promise.all([
      prisma.notification.findMany({
        where: {
          userId,
          ...(options.unreadOnly ? { isRead: false } : {}),
        },
        orderBy: { createdAt: 'desc' },
        take: options.limit,
      }),
      prisma.notification.count({
        where: { userId, isRead: false },
      }),
      this.getSettings(userId),
    ]);

    return {
      unreadCount,
      settings,
      notifications: items.map((item) => ({
        id: item.id,
        category: item.category,
        title: item.title,
        body: item.body,
        isRead: item.isRead,
        scheduledFor: item.scheduledFor ? item.scheduledFor.toISOString() : null,
        sentAt: item.sentAt ? item.sentAt.toISOString() : null,
        createdAt: item.createdAt.toISOString(),
      })),
    };
  },

  async markAsRead(userId: string, notificationId: string) {
    const existing = await prisma.notification.findFirst({
      where: { id: notificationId, userId },
    });

    if (!existing) {
      throw ApiError.notFound('Notification not found');
    }

    const updated = await prisma.notification.update({
      where: { id: existing.id },
      data: { isRead: true },
    });

    return {
      id: updated.id,
      isRead: updated.isRead,
    };
  },

  async markAllAsRead(userId: string) {
    const result = await prisma.notification.updateMany({
      where: { userId, isRead: false },
      data: { isRead: true },
    });
    return { updatedCount: result.count };
  },

  async getSettings(userId: string) {
    const existing = await prisma.notificationSetting.findUnique({
      where: { userId },
    });

    const record =
      existing ??
      (await prisma.notificationSetting.create({
        data: { userId },
      }));

    return {
      dailyRemindersEnabled: record.dailyRemindersEnabled,
      dailyReminderTime: record.dailyReminderTime,
      goalAlertsEnabled: record.goalAlertsEnabled,
      syncAlertsEnabled: record.syncAlertsEnabled,
      weeklySummaryEnabled: record.weeklySummaryEnabled,
      updatedAt: record.updatedAt.toISOString(),
    };
  },

  async updateSettings(userId: string, input: NotificationSettingsInput) {
    const updated = await prisma.notificationSetting.upsert({
      where: { userId },
      create: {
        userId,
        dailyRemindersEnabled: input.dailyRemindersEnabled ?? true,
        dailyReminderTime: input.dailyReminderTime ?? '19:00',
        goalAlertsEnabled: input.goalAlertsEnabled ?? true,
        syncAlertsEnabled: input.syncAlertsEnabled ?? true,
        weeklySummaryEnabled: input.weeklySummaryEnabled ?? true,
      },
      update: {
        ...(input.dailyRemindersEnabled !== undefined
          ? { dailyRemindersEnabled: input.dailyRemindersEnabled }
          : {}),
        ...(input.dailyReminderTime !== undefined
          ? { dailyReminderTime: input.dailyReminderTime }
          : {}),
        ...(input.goalAlertsEnabled !== undefined
          ? { goalAlertsEnabled: input.goalAlertsEnabled }
          : {}),
        ...(input.syncAlertsEnabled !== undefined
          ? { syncAlertsEnabled: input.syncAlertsEnabled }
          : {}),
        ...(input.weeklySummaryEnabled !== undefined
          ? { weeklySummaryEnabled: input.weeklySummaryEnabled }
          : {}),
      },
    });

    return {
      dailyRemindersEnabled: updated.dailyRemindersEnabled,
      dailyReminderTime: updated.dailyReminderTime,
      goalAlertsEnabled: updated.goalAlertsEnabled,
      syncAlertsEnabled: updated.syncAlertsEnabled,
      weeklySummaryEnabled: updated.weeklySummaryEnabled,
      updatedAt: updated.updatedAt.toISOString(),
    };
  },
};
