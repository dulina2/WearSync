import { z } from 'zod';

export const notificationIdParamSchema = z.object({
  id: z
    .string()
    .trim()
    .min(1)
    .max(64)
    .regex(/^[a-zA-Z0-9_-]+$/, 'Invalid notification identifier'),
});

export const listNotificationsQuerySchema = z.object({
  unreadOnly: z
    .enum(['true', 'false'])
    .optional()
    .transform((v) => v === 'true'),
  limit: z.coerce.number().int().min(1).max(100).default(30),
});

export const updateNotificationSettingsSchema = z
  .object({
    dailyRemindersEnabled: z.boolean().optional(),
    dailyReminderTime: z
      .string()
      .regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Time must use 24-hour HH:MM format')
      .optional(),
    goalAlertsEnabled: z.boolean().optional(),
    syncAlertsEnabled: z.boolean().optional(),
    weeklySummaryEnabled: z.boolean().optional(),
  })
  .refine((data) => Object.keys(data).length > 0, {
    message: 'At least one notification preference must be provided',
  });
