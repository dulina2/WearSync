import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockDailyFindMany = jest.fn();
const mockDailyUpsert = jest.fn();
const mockActivityFindMany = jest.fn();
const mockActivityFindFirst = jest.fn();
const mockActivityCount = jest.fn();
const mockActivityCreate = jest.fn();
const mockActivityUpdate = jest.fn();
const mockWorkoutFindMany = jest.fn();
const mockWorkoutCount = jest.fn();
const mockWorkoutCreate = jest.fn();
const mockGoalFindFirst = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
    },
    dailyActivitySummary: {
      findMany: (...args: unknown[]) => mockDailyFindMany(...args),
      upsert: (...args: unknown[]) => mockDailyUpsert(...args),
    },
    activityRecord: {
      findMany: (...args: unknown[]) => mockActivityFindMany(...args),
      findFirst: (...args: unknown[]) => mockActivityFindFirst(...args),
      count: (...args: unknown[]) => mockActivityCount(...args),
      create: (...args: unknown[]) => mockActivityCreate(...args),
      update: (...args: unknown[]) => mockActivityUpdate(...args),
    },
    workoutRecord: {
      findMany: (...args: unknown[]) => mockWorkoutFindMany(...args),
      count: (...args: unknown[]) => mockWorkoutCount(...args),
      create: (...args: unknown[]) => mockWorkoutCreate(...args),
    },
    activityGoal: {
      findFirst: (...args: unknown[]) => mockGoalFindFirst(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 10 Activity Dashboard Summary Endpoints', () => {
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

  it('GET /api/activity/daily requires authentication', async () => {
    const res = await request(app).get('/api/activity/daily');
    expect(res.status).toBe(401);
  });

  it('GET /api/activity/weekly returns aggregated weekly series and goal', async () => {
    mockDailyFindMany.mockResolvedValue([
      {
        summaryDate: new Date('2026-11-29T00:00:00.000Z'),
        totalSteps: 8200,
        totalDistanceMeters: 6150,
        totalActiveMinutes: 54,
        primarySource: 'HEALTH_CONNECT',
      },
      {
        summaryDate: new Date('2026-11-30T00:00:00.000Z'),
        totalSteps: 7420,
        totalDistanceMeters: 5565,
        totalActiveMinutes: 48,
        primarySource: 'HEALTH_CONNECT',
      },
    ]);
    mockActivityFindMany.mockResolvedValue([
      {
        id: 'act-1',
        steps: 7420,
        distanceMeters: 5565,
        activeMinutes: 48,
        dataSource: 'HEALTH_CONNECT',
        isDemo: false,
        recordedStartAt: new Date('2026-11-30T08:00:00.000Z'),
        recordedEndAt: new Date('2026-11-30T09:00:00.000Z'),
      },
    ]);
    mockGoalFindFirst.mockResolvedValue({ targetValue: 10000 });

    const res = await request(app)
      .get('/api/activity/weekly?date=2026-11-30')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.summary.totalSteps).toBe(15620);
    expect(res.body.summary.dailyStepGoal).toBe(10000);
    expect(res.body.summary.isDemo).toBe(false);
    expect(res.body.summary.series).toHaveLength(2);
  });

  it('GET /api/activity/daily validates date query parameter format', async () => {
    const res = await request(app)
      .get('/api/activity/daily?date=not-a-date')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('BAD_REQUEST');
  });

  it('GET /api/activity/history returns paginated records, workouts, and source tags', async () => {
    mockActivityFindMany.mockResolvedValue([
      {
        id: 'act-1',
        steps: 3100,
        distanceMeters: 2325,
        activeMinutes: 25,
        caloriesKcal: 140,
        dataSource: 'MANUAL',
        isDemo: false,
        recordedStartAt: new Date('2026-12-01T08:00:00.000Z'),
        recordedEndAt: new Date('2026-12-01T08:25:00.000Z'),
      },
    ]);
    mockActivityCount.mockResolvedValue(1);
    mockWorkoutFindMany.mockResolvedValue([
      {
        id: 'wk-1',
        workoutType: 'Walking',
        durationMinutes: 25,
        distanceMeters: 2325,
        caloriesKcal: 140,
        avgHeartRate: 112,
        dataSource: 'MANUAL',
        isDemo: false,
        startedAt: new Date('2026-12-01T08:00:00.000Z'),
        endedAt: new Date('2026-12-01T08:25:00.000Z'),
      },
    ]);

    const res = await request(app)
      .get('/api/activity/history?page=1&limit=20&dataSource=MANUAL')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(res.body.records).toHaveLength(1);
    expect(res.body.workouts).toHaveLength(1);
    expect(res.body.pagination.total).toBe(1);
  });

  it('POST /api/activity/manual forces MANUAL provenance and recomputes daily rollup', async () => {
    mockActivityCreate.mockResolvedValue({
      id: 'act-manual-1',
      steps: 2500,
      distanceMeters: 1850,
      activeMinutes: 22,
      caloriesKcal: 110,
      dataSource: 'MANUAL',
      isDemo: false,
      recordedStartAt: new Date('2026-12-01T12:00:00.000Z'),
      recordedEndAt: new Date('2026-12-01T12:22:00.000Z'),
    });
    mockActivityFindMany.mockResolvedValue([
      {
        steps: 2500,
        distanceMeters: 1850,
        activeMinutes: 22,
        dataSource: 'MANUAL',
      },
    ]);
    mockDailyUpsert.mockResolvedValue({});

    const res = await request(app)
      .post('/api/activity/manual')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        steps: 2500,
        distanceMeters: 1850,
        activeMinutes: 22,
        caloriesKcal: 110,
        recordedStartAt: '2026-12-01T12:00:00.000Z',
        recordedEndAt: '2026-12-01T12:22:00.000Z',
      });

    expect(res.status).toBe(201);
    expect(res.body.record.dataSource).toBe('MANUAL');
    expect(res.body.record.isDemo).toBe(false);
    expect(mockDailyUpsert).toHaveBeenCalledTimes(1);
  });

  it('DELETE /api/activity/:id soft-deletes owned record and updates rollup', async () => {
    mockActivityFindFirst.mockResolvedValue({
      id: 'act-manual-1',
      userId: 'user-1',
      recordedStartAt: new Date('2026-12-01T12:00:00.000Z'),
      deletedAt: null,
    });
    mockActivityUpdate.mockResolvedValue({ id: 'act-manual-1' });
    mockActivityFindMany.mockResolvedValue([]);
    mockDailyUpsert.mockResolvedValue({});

    const res = await request(app)
      .delete('/api/activity/act-manual-1')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(mockActivityUpdate).toHaveBeenCalledTimes(1);
    expect(mockDailyUpsert).toHaveBeenCalledTimes(1);
  });
});
