import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockHeartRateFindMany = jest.fn();
const mockHeartRateCreate = jest.fn();
const mockSleepFindMany = jest.fn();
const mockSleepCreate = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
    },
    heartRateRecord: {
      findMany: (...args: unknown[]) => mockHeartRateFindMany(...args),
      create: (...args: unknown[]) => mockHeartRateCreate(...args),
    },
    sleepRecord: {
      findMany: (...args: unknown[]) => mockSleepFindMany(...args),
      create: (...args: unknown[]) => mockSleepCreate(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { HEALTH_INFORMATIONAL_DISCLAIMER } from '../src/services/healthMetrics.service';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 16 Heart-Rate & Sleep Metrics Endpoints', () => {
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

  it('GET /api/metrics/heart-rate requires authentication', async () => {
    const res = await request(app).get('/api/metrics/heart-rate');
    expect(res.status).toBe(401);
  });

  it('GET /api/metrics/heart-rate returns stats, provenance, and non-medical disclaimer', async () => {
    mockHeartRateFindMany.mockResolvedValue([
      {
        id: 'hr-1',
        bpm: 74,
        measurementContext: 'ACTIVE',
        dataSource: 'BLE_GATT',
        isDemo: false,
        measuredAt: new Date('2026-12-01T09:00:00.000Z'),
      },
      {
        id: 'hr-2',
        bpm: 60,
        measurementContext: 'RESTING',
        dataSource: 'BLE_GATT',
        isDemo: false,
        measuredAt: new Date('2026-12-01T07:00:00.000Z'),
      },
      {
        id: 'hr-3',
        bpm: 64,
        measurementContext: 'RESTING',
        dataSource: 'HEALTH_CONNECT',
        isDemo: false,
        measuredAt: new Date('2026-11-30T07:00:00.000Z'),
      },
    ]);

    const res = await request(app)
      .get('/api/metrics/heart-rate?days=7')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.summary.latestBpm).toBe(74);
    expect(res.body.summary.minBpm).toBe(60);
    expect(res.body.summary.maxBpm).toBe(74);
    expect(res.body.summary.avgBpm).toBe(66);
    expect(res.body.summary.restingAvgBpm).toBe(62);
    expect(res.body.summary.primarySource).toBe('BLE_GATT');
    expect(res.body.summary.isDemo).toBe(false);
    expect(res.body.summary.disclaimer).toBe(HEALTH_INFORMATIONAL_DISCLAIMER);
    expect(res.body.summary.records).toHaveLength(3);
  });

  it('POST /api/metrics/heart-rate/manual enforces MANUAL provenance and non-demo flag', async () => {
    mockHeartRateCreate.mockResolvedValue({
      id: 'hr-manual-1',
      bpm: 68,
      measurementContext: 'RESTING',
      dataSource: 'MANUAL',
      isDemo: false,
      measuredAt: new Date('2026-12-01T08:15:00.000Z'),
    });

    const res = await request(app)
      .post('/api/metrics/heart-rate/manual')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        bpm: 68,
        measurementContext: 'RESTING',
        measuredAt: '2026-12-01T08:15:00.000Z',
        dataSource: 'BLE_GATT',
        isDemo: true,
      });

    expect(res.status).toBe(201);
    expect(res.body.record.dataSource).toBe('MANUAL');
    expect(res.body.record.isDemo).toBe(false);
    expect(mockHeartRateCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          userId: 'user-1',
          dataSource: 'MANUAL',
          isDemo: false,
        }),
      }),
    );
  });

  it('GET /api/metrics/sleep returns average duration, stage durations, and disclaimer', async () => {
    mockSleepFindMany.mockResolvedValue([
      {
        id: 'slp-1',
        sleepStartAt: new Date('2026-11-30T23:00:00.000Z'),
        sleepEndAt: new Date('2026-12-01T06:30:00.000Z'),
        durationMinutes: 450,
        deepMinutes: 95,
        lightMinutes: 230,
        remMinutes: 105,
        awakeMinutes: 20,
        dataSource: 'HEALTH_CONNECT',
        isDemo: false,
      },
      {
        id: 'slp-2',
        sleepStartAt: new Date('2026-11-29T23:30:00.000Z'),
        sleepEndAt: new Date('2026-11-30T06:30:00.000Z'),
        durationMinutes: 420,
        deepMinutes: 80,
        lightMinutes: 225,
        remMinutes: 95,
        awakeMinutes: 20,
        dataSource: 'HEALTH_CONNECT',
        isDemo: false,
      },
    ]);

    const res = await request(app)
      .get('/api/metrics/sleep?days=14')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(res.body.summary.totalNights).toBe(2);
    expect(res.body.summary.avgDurationMinutes).toBe(435);
    expect(res.body.summary.disclaimer).toBe(HEALTH_INFORMATIONAL_DISCLAIMER);
    expect(res.body.summary.nights[0]).toMatchObject({
      deepMinutes: 95,
      lightMinutes: 230,
      remMinutes: 105,
      awakeMinutes: 20,
    });
  });

  it('POST /api/metrics/sleep/manual validates sleepEndAt > sleepStartAt', async () => {
    const invalidRes = await request(app)
      .post('/api/metrics/sleep/manual')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        sleepStartAt: '2026-12-01T07:00:00.000Z',
        sleepEndAt: '2026-12-01T06:00:00.000Z',
      });

    expect(invalidRes.status).toBe(400);
    expect(invalidRes.body.error.code).toBe('BAD_REQUEST');
    expect(mockSleepCreate).not.toHaveBeenCalled();

    mockSleepCreate.mockResolvedValue({
      id: 'slp-manual-1',
      sleepStartAt: new Date('2026-11-30T23:00:00.000Z'),
      sleepEndAt: new Date('2026-12-01T06:45:00.000Z'),
      durationMinutes: 465,
      deepMinutes: 90,
      lightMinutes: 250,
      remMinutes: 110,
      awakeMinutes: 15,
      dataSource: 'MANUAL',
      isDemo: false,
    });

    const validRes = await request(app)
      .post('/api/metrics/sleep/manual')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        sleepStartAt: '2026-11-30T23:00:00.000Z',
        sleepEndAt: '2026-12-01T06:45:00.000Z',
        deepMinutes: 90,
        lightMinutes: 250,
        remMinutes: 110,
        awakeMinutes: 15,
      });

    expect(validRes.status).toBe(201);
    expect(validRes.body.record.durationMinutes).toBe(465);
    expect(validRes.body.record.dataSource).toBe('MANUAL');
    expect(validRes.body.record.isDemo).toBe(false);
  });
});
