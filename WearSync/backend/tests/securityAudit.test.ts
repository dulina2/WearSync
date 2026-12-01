import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockUserUpdate = jest.fn();
const mockActivityFindFirst = jest.fn();
const mockActivityCreate = jest.fn();
const mockDailyUpsert = jest.fn();
const mockActivityFindMany = jest.fn();
const mockDeviceFindFirst = jest.fn();
const mockGoalFindFirst = jest.fn();
const mockNotifFindFirst = jest.fn();
const mockConvFindFirst = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
      update: (...args: unknown[]) => mockUserUpdate(...args),
    },
    activityRecord: {
      findFirst: (...args: unknown[]) => mockActivityFindFirst(...args),
      findMany: (...args: unknown[]) => mockActivityFindMany(...args),
      create: (...args: unknown[]) => mockActivityCreate(...args),
    },
    dailyActivitySummary: {
      upsert: (...args: unknown[]) => mockDailyUpsert(...args),
    },
    device: {
      findFirst: (...args: unknown[]) => mockDeviceFindFirst(...args),
    },
    activityGoal: {
      findFirst: (...args: unknown[]) => mockGoalFindFirst(...args),
    },
    notification: {
      findFirst: (...args: unknown[]) => mockNotifFindFirst(...args),
    },
    aiConversation: {
      findFirst: (...args: unknown[]) => mockConvFindFirst(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 21 OWASP API Security, Ownership & Validation Audit', () => {
  const app = createApp();
  const userAToken = signAccessToken({
    sub: 'user-a',
    email: 'a@wearsync.dev',
    role: 'USER',
  });

  beforeEach(() => {
    jest.clearAllMocks();
    mockUserFindFirst.mockResolvedValue({
      id: 'user-a',
      email: 'a@wearsync.dev',
      role: 'USER',
    });
  });

  it('sets Helmet security headers, hides X-Powered-By, and restricts CORS origins', async () => {
    const allowedRes = await request(app)
      .get('/api/health')
      .set('Origin', 'http://localhost:3000');

    expect(allowedRes.status).toBe(200);
    expect(allowedRes.headers['x-powered-by']).toBeUndefined();
    expect(allowedRes.headers['x-content-type-options']).toBe('nosniff');
    expect(allowedRes.headers['access-control-allow-origin']).toBe(
      'http://localhost:3000',
    );

    const blockedRes = await request(app)
      .get('/api/health')
      .set('Origin', 'https://untrusted.example');

    expect(blockedRes.status).toBe(200);
    expect(blockedRes.headers['access-control-allow-origin']).toBeUndefined();
  });

  it('returns 400 INVALID_JSON cleanly for malformed JSON bodies without 500 leaks', async () => {
    const res = await request(app)
      .post('/api/auth/login')
      .set('Content-Type', 'application/json')
      .send('{"email": "broken');

    expect(res.status).toBe(400);
    expect(res.body.success).toBe(false);
    expect(res.body.error.code).toBe('INVALID_JSON');
  });

  it('enforces Bearer JWT authentication across all protected API groups', async () => {
    const protectedRequests = [
      request(app).get('/api/users/me'),
      request(app).get('/api/users/settings'),
      request(app).get('/api/users/consents'),
      request(app).get('/api/activity/daily'),
      request(app).get('/api/devices'),
      request(app).get('/api/sync/logs'),
      request(app).get('/api/metrics/heart-rate'),
      request(app).get('/api/goals'),
      request(app).get('/api/notifications'),
      request(app).get('/api/insights'),
    ];

    const responses = await Promise.all(protectedRequests);
    for (const res of responses) {
      expect(res.status).toBe(401);
    }
  });

  it('enforces strict ownership scoping (BOLA protection) on single-resource routes', async () => {
    mockActivityFindFirst.mockResolvedValue(null);
    mockDeviceFindFirst.mockResolvedValue(null);
    mockGoalFindFirst.mockResolvedValue(null);
    mockNotifFindFirst.mockResolvedValue(null);
    mockConvFindFirst.mockResolvedValue(null);

    const actRes = await request(app)
      .get('/api/activity/foreign-rec-1')
      .set('Authorization', `Bearer ${userAToken}`);
    expect(actRes.status).toBe(404);
    expect(mockActivityFindFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ id: 'foreign-rec-1', userId: 'user-a' }),
      }),
    );

    const devRes = await request(app)
      .get('/api/devices/foreign-dev-1')
      .set('Authorization', `Bearer ${userAToken}`);
    expect(devRes.status).toBe(404);
    expect(mockDeviceFindFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ id: 'foreign-dev-1', userId: 'user-a' }),
      }),
    );

    const goalRes = await request(app)
      .delete('/api/goals/foreign-goal-1')
      .set('Authorization', `Bearer ${userAToken}`);
    expect(goalRes.status).toBe(404);
    expect(mockGoalFindFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ id: 'foreign-goal-1', userId: 'user-a' }),
      }),
    );

    const notifRes = await request(app)
      .post('/api/notifications/foreign-notif-1/read')
      .set('Authorization', `Bearer ${userAToken}`);
    expect(notifRes.status).toBe(404);
    expect(mockNotifFindFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ id: 'foreign-notif-1', userId: 'user-a' }),
      }),
    );

    const convRes = await request(app)
      .get('/api/insights/conversations/foreign-conv-1')
      .set('Authorization', `Bearer ${userAToken}`);
    expect(convRes.status).toBe(404);
    expect(mockConvFindFirst).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({ id: 'foreign-conv-1', userId: 'user-a' }),
      }),
    );
  });

  it('rejects unsafe avatarUrl schemes and enforces MANUAL/non-demo provenance on manual writes', async () => {
    const xssAvatarRes = await request(app)
      .put('/api/users/me')
      .set('Authorization', `Bearer ${userAToken}`)
      .send({ avatarUrl: 'javascript:alert(1)' });

    expect(xssAvatarRes.status).toBe(400);
    expect(mockUserUpdate).not.toHaveBeenCalled();

    mockActivityCreate.mockResolvedValue({
      id: 'act-1',
      steps: 1000,
      distanceMeters: 750,
      activeMinutes: 12,
      caloriesKcal: null,
      dataSource: 'MANUAL',
      isDemo: false,
      recordedStartAt: new Date('2026-12-01T08:00:00.000Z'),
      recordedEndAt: new Date('2026-12-01T08:12:00.000Z'),
    });
    mockActivityFindMany.mockResolvedValue([]);
    mockDailyUpsert.mockResolvedValue({});

    const spoofRes = await request(app)
      .post('/api/activity/manual')
      .set('Authorization', `Bearer ${userAToken}`)
      .send({
        userId: 'other-user',
        dataSource: 'BLE_GATT',
        isDemo: true,
        steps: 1000,
        distanceMeters: 750,
        activeMinutes: 12,
        recordedStartAt: '2026-12-01T08:00:00.000Z',
        recordedEndAt: '2026-12-01T08:12:00.000Z',
      });

    expect(spoofRes.status).toBe(201);
    expect(mockActivityCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          userId: 'user-a',
          dataSource: 'MANUAL',
          isDemo: false,
        }),
      }),
    );
  });

  it('publishes complete OpenAPI 3.0.3 documentation at GET /api/docs.json', async () => {
    const res = await request(app).get('/api/docs.json');
    expect(res.status).toBe(200);
    expect(res.body.openapi).toBe('3.0.3');
    expect(res.body.info.version).toBe('1.0.0');

    const documentedPaths = Object.keys(res.body.paths);
    expect(documentedPaths).toEqual(
      expect.arrayContaining([
        '/health',
        '/auth/login',
        '/users/me',
        '/users/settings',
        '/users/consents',
        '/activity/daily',
        '/activity/weekly',
        '/activity/monthly',
        '/activity/history',
        '/devices',
        '/sync/batch',
        '/metrics/heart-rate',
        '/metrics/sleep',
        '/goals',
        '/notifications',
        '/insights',
        '/insights/summary',
        '/insights/chat',
      ]),
    );
  });
});
