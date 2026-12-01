import fs from 'fs';
import path from 'path';
import { PrismaClient } from '@prisma/client';

describe('Phase 7 MySQL & Prisma Schema Verification', () => {
  it('defines all 19 normalized MySQL tables in prisma/schema.prisma', () => {
    const schemaPath = path.resolve(__dirname, '../prisma/schema.prisma');
    const schemaContent = fs.readFileSync(schemaPath, 'utf8');

    const expectedTables = [
      'users',
      'user_profiles',
      'devices',
      'device_connections',
      'device_sync_logs',
      'activity_records',
      'daily_activity_summaries',
      'heart_rate_records',
      'sleep_records',
      'workout_records',
      'activity_goals',
      'notifications',
      'notification_settings',
      'user_settings',
      'refresh_tokens',
      'ai_insight_records',
      'ai_conversations',
      'ai_messages',
      'privacy_consents',
    ];

    for (const tableName of expectedTables) {
      expect(schemaContent).toContain(`@@map("${tableName}")`);
    }
  });

  it('exposes all 19 generated PrismaClient model delegates', () => {
    const client = new PrismaClient();
    const expectedDelegates = [
      'user',
      'userProfile',
      'device',
      'deviceConnection',
      'deviceSyncLog',
      'activityRecord',
      'dailyActivitySummary',
      'heartRateRecord',
      'sleepRecord',
      'workoutRecord',
      'activityGoal',
      'notification',
      'notificationSetting',
      'userSetting',
      'refreshToken',
      'aiInsightRecord',
      'aiConversation',
      'aiMessage',
      'privacyConsent',
    ] as const;

    for (const delegate of expectedDelegates) {
      expect(typeof (client as unknown as Record<string, unknown>)[delegate]).toBe(
        'object',
      );
    }
  });
});
