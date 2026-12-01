import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockGoalFindMany = jest.fn();
const mockGoalFindFirst = jest.fn();
const mockGoalCreate = jest.fn();
const mockGoalUpdate = jest.fn();
const mockDailyFindMany = jest.fn();
const mockSleepFindMany = jest.fn();
const mockNotifFindMany = jest.fn();
const mockNotifFindFirst = jest.fn();
const mockNotifCount = jest.fn();
const mockNotifCreate = jest.fn();
const mockNotifUpdate = jest.fn();
const mockNotifUpdateMany = jest.fn();
const mockNotifSettingFindUnique = jest.fn();
const mockNotifSettingCreate = jest.fn();
const mockNotifSettingUpsert = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
    },
    activityGoal: {
      findMany: (...args: unknown[]) => mockGoalFindMany(...args),
      findFirst: (...args: unknown[]) => mockGoalFindFirst(...args),
      create: (...args: unknown[]) => mockGoalCreate(...args),
      update: (...args: unknown[]) => mockGoalUpdate(...args),
    },
    dailyActivitySummary: {
      findMany: (...args: unknown[]) => mockDailyFindMany(...args),
    },
    sleepRecord: {
      findMany: (...args: unknown[]) => mockSleepFindMany(...args),
    },
    notification: {
      findMany: (...args: unknown[]) => mockNotifFindMany(...args),
      findFirst: (...args: unknown[]) => mockNotifFindFirst(...args),
      count: (...args: unknown[]) => mockNotifCount(...args),
      create: (...args: unknown[]) => mockNotifCreate(...args),
      update: (...args: unknown[]) => mockNotifUpdate(...args),
      updateMany: (...args: unknown[]) => mockNotifUpdateMany(...args),
    },
    notificationSetting: {
      findUnique: (...args: unknown[]) => mockNotifSettingFindUnique(...args),
      create: (...args: unknown[]) => mockNotifSettingCreate(...args),
      upsert: (...args: unknown[]) => mockNotifSettingUpsert(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 17 Goals & Notifications Endpoints', () => {
  const app = createApp();
  const validToken = signAccessToken({
    sub: 'user-1',
    email: 'alex@example.com',
    role: 'USER',
  });

  beforeEach(() => {
    jest.clearAllMocks();
    mockUserFindFirst.mockResolvedValue({
      id: 'user-1',
      email: 'alex@example.com',
      role: 'USER',
    });
  });

  it('requires authentication for /api/goals and /api/notifications', async () => {
    const goalsRes = await request(app).get('/api/goals');
    const notifsRes = await request(app).get('/api/notifications');

    expect(goalsRes.status).toBe(401);
    expect(notifsRes.status).toBe(401);
  });

  it('GET /api/goals computes real currentValue and progressRatio from daily rollups', async () => {
    mockGoalFindMany.mockResolvedValue([
      {
        id: 'goal-1',
        goalType: 'STEPS',
        targetValue: 10000,
        period: 'DAILY',
        isActive: true,
        startsAt: new Date('2026-12-01T00:00:00.000Z'),
        endsAt: null,
        createdAt: new Date('2026-12-01T00:00:00.000Z'),
        updatedAt: new Date('2026-12-01T00:00:00.000Z'),
      },
    ]);
    mockDailyFindMany.mockResolvedValue([
      {
        totalSteps: 6500,
        totalActiveMinutes: 40,
        totalDistanceMeters: 4800,
      },
    ]);

    const res = await request(app)
      .get('/api/goals')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(res.body.goals).toHaveLength(1);
    expect(res.body.goals[0]).toMatchObject({
      id: 'goal-1',
      goalType: 'STEPS',
      targetValue: 10000,
      currentValue: 6500,
      progressRatio: 0.65,
    });
  });

  it('POST /api/goals creates goal and logs a GOAL_PROGRESS notification when enabled', async () => {
    mockGoalCreate.mockResolvedValue({
      id: 'goal-new',
      goalType: 'ACTIVE_MINUTES',
      targetValue: 45,
      period: 'DAILY',
      isActive: true,
      startsAt: new Date('2026-12-01T00:00:00.000Z'),
      endsAt: null,
      createdAt: new Date('2026-12-01T08:00:00.000Z'),
      updatedAt: new Date('2026-12-01T08:00:00.000Z'),
    });
    mockNotifSettingFindUnique.mockResolvedValue({ goalAlertsEnabled: true });
    mockNotifCreate.mockResolvedValue({ id: 'n-1' });
    mockDailyFindMany.mockResolvedValue([]);

    const res = await request(app)
      .post('/api/goals')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        goalType: 'ACTIVE_MINUTES',
        targetValue: 45,
        period: 'DAILY',
      });

    expect(res.status).toBe(201);
    expect(res.body.goal.goalType).toBe('ACTIVE_MINUTES');
    expect(mockNotifCreate).toHaveBeenCalledTimes(1);
  });

  it('PUT & DELETE /api/goals/:id enforce ownership and soft-delete', async () => {
    mockGoalFindFirst.mockResolvedValueOnce(null);

    const missingRes = await request(app)
      .put('/api/goals/other-user-goal')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ targetValue: 12000 });
    expect(missingRes.status).toBe(404);

    mockGoalFindFirst.mockResolvedValueOnce({
      id: 'goal-1',
      userId: 'user-1',
      deletedAt: null,
    });
    mockGoalUpdate.mockResolvedValueOnce({ id: 'goal-1' });

    const deleteRes = await request(app)
      .delete('/api/goals/goal-1')
      .set('Authorization', `Bearer ${validToken}`);

    expect(deleteRes.status).toBe(200);
    expect(mockGoalUpdate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ isActive: false }),
      }),
    );
  });

  it('GET /api/notifications, mark read, and settings validation', async () => {
    mockNotifFindMany.mockResolvedValue([
      {
        id: 'n-1',
        category: 'GOAL_PROGRESS',
        title: 'Goal Created',
        body: 'Tracking daily target',
        isRead: false,
        scheduledFor: null,
        sentAt: new Date('2026-12-01T08:00:00.000Z'),
        createdAt: new Date('2026-12-01T08:00:00.000Z'),
      },
    ]);
    mockNotifCount.mockResolvedValue(1);
    mockNotifSettingFindUnique.mockResolvedValue({
      dailyRemindersEnabled: true,
      dailyReminderTime: '19:00',
      goalAlertsEnabled: true,
      syncAlertsEnabled: true,
      weeklySummaryEnabled: true,
      updatedAt: new Date('2026-12-01T08:00:00.000Z'),
    });

    const listRes = await request(app)
      .get('/api/notifications')
      .set('Authorization', `Bearer ${validToken}`);

    expect(listRes.status).toBe(200);
    expect(listRes.body.unreadCount).toBe(1);
    expect(listRes.body.notifications).toHaveLength(1);
    expect(listRes.body.settings.dailyReminderTime).toBe('19:00');

    const badTimeRes = await request(app)
      .put('/api/notifications/settings')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ dailyReminderTime: '25:99' });

    expect(badTimeRes.status).toBe(400);

    mockNotifSettingUpsert.mockResolvedValue({
      dailyRemindersEnabled: true,
      dailyReminderTime: '08:30',
      goalAlertsEnabled: true,
      syncAlertsEnabled: false,
      weeklySummaryEnabled: true,
      updatedAt: new Date('2026-12-01T09:00:00.000Z'),
    });

    const validTimeRes = await request(app)
      .put('/api/notifications/settings')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ dailyReminderTime: '08:30', syncAlertsEnabled: false });

    expect(validTimeRes.status).toBe(200);
    expect(validTimeRes.body.settings.dailyReminderTime).toBe('08:30');
    expect(validTimeRes.body.settings.syncAlertsEnabled).toBe(false);

    mockNotifFindFirst.mockResolvedValue({ id: 'n-1', userId: 'user-1' });
    mockNotifUpdate.mockResolvedValue({ id: 'n-1', isRead: true });
    const readRes = await request(app)
      .post('/api/notifications/n-1/read')
      .set('Authorization', `Bearer ${validToken}`);
    expect(readRes.status).toBe(200);
    expect(readRes.body.notification.isRead).toBe(true);
  });
});
