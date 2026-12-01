import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockDeviceFindFirst = jest.fn();
const mockDeviceUpdate = jest.fn();
const mockSyncLogCreate = jest.fn();
const mockSyncLogFindMany = jest.fn();
const mockActivityFindMany = jest.fn();
const mockActivityCreateMany = jest.fn();
const mockHrFindMany = jest.fn();
const mockHrCreateMany = jest.fn();
const mockSleepFindMany = jest.fn();
const mockSleepCreateMany = jest.fn();
const mockWorkoutFindMany = jest.fn();
const mockWorkoutCreateMany = jest.fn();
const mockSummaryUpsert = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
    },
    device: {
      findFirst: (...args: unknown[]) => mockDeviceFindFirst(...args),
      update: (...args: unknown[]) => mockDeviceUpdate(...args),
    },
    deviceSyncLog: {
      create: (...args: unknown[]) => mockSyncLogCreate(...args),
      findMany: (...args: unknown[]) => mockSyncLogFindMany(...args),
    },
    activityRecord: {
      findMany: (...args: unknown[]) => mockActivityFindMany(...args),
      createMany: (...args: unknown[]) => mockActivityCreateMany(...args),
    },
    heartRateRecord: {
      findMany: (...args: unknown[]) => mockHrFindMany(...args),
      createMany: (...args: unknown[]) => mockHrCreateMany(...args),
    },
    sleepRecord: {
      findMany: (...args: unknown[]) => mockSleepFindMany(...args),
      createMany: (...args: unknown[]) => mockSleepCreateMany(...args),
    },
    workoutRecord: {
      findMany: (...args: unknown[]) => mockWorkoutFindMany(...args),
      createMany: (...args: unknown[]) => mockWorkoutCreateMany(...args),
    },
    dailyActivitySummary: {
      upsert: (...args: unknown[]) => mockSummaryUpsert(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 12 Wearable Integration Architecture Endpoints', () => {
  const app = createApp();
  const token = signAccessToken({
    sub: 'user-1',
    email: 'alex@example.com',
    role: 'USER',
  });
  const deviceUuid = '11111111-1111-4111-8111-111111111111';

  beforeEach(() => {
    jest.clearAllMocks();
    mockUserFindFirst.mockResolvedValue({
      id: 'user-1',
      email: 'alex@example.com',
      role: 'USER',
    });
  });

  it('POST /api/sync/batch requires authentication', async () => {
    const res = await request(app).post('/api/sync/batch').send({});
    expect(res.status).toBe(401);
  });

  it('POST /api/sync/batch deduplicates in-batch and existing externalRecordIds and updates daily rollup', async () => {
    mockDeviceFindFirst.mockResolvedValue({
      id: deviceUuid,
      userId: 'user-1',
      status: 'CONNECTED',
      deletedAt: null,
    });
    // First call: existing externalRecordId check; Second call: dayRecords recompute
    mockActivityFindMany
      .mockResolvedValueOnce([{ externalRecordId: 'hc-step-existing' }])
      .mockResolvedValueOnce([
        { steps: 1200, distanceMeters: 900, activeMinutes: 12 },
        { steps: 2400, distanceMeters: 1800, activeMinutes: 20 },
      ]);
    mockHrFindMany.mockResolvedValueOnce([]);
    mockActivityCreateMany.mockResolvedValue({ count: 1 });
    mockHrCreateMany.mockResolvedValue({ count: 1 });
    mockSummaryUpsert.mockResolvedValue({});
    mockSyncLogCreate.mockResolvedValue({
      id: 'log-1',
      recordsSynced: 2,
      status: 'SUCCESS',
    });
    mockDeviceUpdate.mockResolvedValue({ id: deviceUuid });

    const res = await request(app)
      .post('/api/sync/batch')
      .set('Authorization', `Bearer ${token}`)
      .send({
        deviceId: deviceUuid,
        dataSource: 'HEALTH_CONNECT',
        activityRecords: [
          {
            externalRecordId: 'hc-step-existing',
            steps: 1200,
            distanceMeters: 900,
            activeMinutes: 12,
            recordedStartAt: '2026-12-01T07:00:00.000Z',
            recordedEndAt: '2026-12-01T08:00:00.000Z',
          },
          {
            externalRecordId: 'hc-step-new',
            steps: 2400,
            distanceMeters: 1800,
            activeMinutes: 20,
            recordedStartAt: '2026-12-01T08:00:00.000Z',
            recordedEndAt: '2026-12-01T09:00:00.000Z',
          },
          {
            externalRecordId: 'hc-step-new',
            steps: 2400,
            distanceMeters: 1800,
            activeMinutes: 20,
            recordedStartAt: '2026-12-01T08:00:00.000Z',
            recordedEndAt: '2026-12-01T09:00:00.000Z',
          },
        ],
        heartRateRecords: [
          {
            externalRecordId: 'hc-hr-1',
            bpm: 72,
            measurementContext: 'RESTING',
            measuredAt: '2026-12-01T08:15:00.000Z',
          },
        ],
      });

    expect(res.status).toBe(200);
    expect(res.body.inserted).toEqual({
      activity: 1,
      heartRate: 1,
      sleep: 0,
      workouts: 0,
    });
    expect(res.body.totalInserted).toBe(2);
    expect(res.body.skippedDuplicates).toBe(2);
    expect(mockSummaryUpsert).toHaveBeenCalledTimes(1);
    expect(mockSyncLogCreate).toHaveBeenCalledTimes(1);
  });

  it('POST /api/sync/batch rejects UNSUPPORTED devices with 400', async () => {
    mockDeviceFindFirst.mockResolvedValue({
      id: deviceUuid,
      userId: 'user-1',
      status: 'UNSUPPORTED',
      deletedAt: null,
    });

    const res = await request(app)
      .post('/api/sync/batch')
      .set('Authorization', `Bearer ${token}`)
      .send({
        deviceId: deviceUuid,
        dataSource: 'MANUFACTURER_SDK',
        activityRecords: [],
      });

    expect(res.status).toBe(400);
  });

  it('GET /api/sync/logs returns sync history scoped to req.user.id', async () => {
    mockSyncLogFindMany.mockResolvedValue([
      {
        id: 'log-1',
        deviceId: deviceUuid,
        dataSource: 'BLE_GATT',
        status: 'SUCCESS',
        recordsSynced: 5,
      },
    ]);

    const res = await request(app)
      .get('/api/sync/logs?limit=10')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.logs).toHaveLength(1);
    expect(mockSyncLogFindMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1' },
        take: 10,
      }),
    );
  });

  it('POST /api/sync/batch ingests HEALTH_CONNECT sleep and workout records', async () => {
    mockSleepFindMany.mockResolvedValue([]);
    mockWorkoutFindMany.mockResolvedValue([]);
    mockSleepCreateMany.mockResolvedValue({ count: 1 });
    mockWorkoutCreateMany.mockResolvedValue({ count: 1 });

    const res = await request(app)
      .post('/api/sync/batch')
      .set('Authorization', `Bearer ${token}`)
      .send({
        dataSource: 'HEALTH_CONNECT',
        sleepRecords: [
          {
            externalRecordId: 'hc_sleep_2026-12-01',
            sleepStartAt: '2026-11-30T23:00:00.000Z',
            sleepEndAt: '2026-12-01T06:30:00.000Z',
            durationMinutes: 450,
            deepMinutes: 90,
            lightMinutes: 270,
            remMinutes: 90,
          },
        ],
        workoutRecords: [
          {
            externalRecordId: 'hc_workout_1',
            workoutType: 'RUNNING',
            durationMinutes: 30,
            distanceMeters: 4200,
            caloriesKcal: 310,
            startedAt: '2026-12-01T07:15:00.000Z',
            endedAt: '2026-12-01T07:45:00.000Z',
          },
        ],
      });

    expect(res.status).toBe(200);
    expect(res.body.inserted).toEqual({
      activity: 0,
      heartRate: 0,
      sleep: 1,
      workouts: 1,
    });
    expect(mockSleepCreateMany).toHaveBeenCalledTimes(1);
    expect(mockWorkoutCreateMany).toHaveBeenCalledTimes(1);
  });
});
