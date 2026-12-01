import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockUserUpdate = jest.fn();
const mockUserProfileUpdate = jest.fn();
const mockRefreshTokenUpdateMany = jest.fn();
const mockUserSettingFindUnique = jest.fn();
const mockUserSettingCreate = jest.fn();
const mockUserSettingUpsert = jest.fn();
const mockConsentFindMany = jest.fn();
const mockConsentCreate = jest.fn();
const mockTransaction = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
      update: (...args: unknown[]) => mockUserUpdate(...args),
    },
    userProfile: {
      update: (...args: unknown[]) => mockUserProfileUpdate(...args),
    },
    refreshToken: {
      updateMany: (...args: unknown[]) => mockRefreshTokenUpdateMany(...args),
    },
    userSetting: {
      findUnique: (...args: unknown[]) => mockUserSettingFindUnique(...args),
      create: (...args: unknown[]) => mockUserSettingCreate(...args),
      upsert: (...args: unknown[]) => mockUserSettingUpsert(...args),
    },
    privacyConsent: {
      findMany: (...args: unknown[]) => mockConsentFindMany(...args),
      create: (...args: unknown[]) => mockConsentCreate(...args),
    },
    $transaction: (...args: unknown[]) => mockTransaction(...args),
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 19 Profile, Settings & Privacy Consents Endpoints', () => {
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

  it('requires authentication on /api/users/settings and /api/users/consents', async () => {
    const settingsRes = await request(app).get('/api/users/settings');
    const consentsRes = await request(app).get('/api/users/consents');

    expect(settingsRes.status).toBe(401);
    expect(consentsRes.status).toBe(401);
  });

  it('PUT /api/users/me updates profile fields including timezone and height/weight', async () => {
    mockUserProfileUpdate.mockResolvedValue({
      fullName: 'Alex Rivera',
      timezone: 'America/New_York',
      heightCm: 175,
      weightKg: 70,
    });

    const res = await request(app)
      .put('/api/users/me')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        fullName: 'Alex Rivera',
        timezone: 'America/New_York',
        heightCm: 175,
        weightKg: 70,
      });

    expect(res.status).toBe(200);
    expect(res.body.profile.fullName).toBe('Alex Rivera');
    expect(res.body.profile.timezone).toBe('America/New_York');
  });

  it('GET & PUT /api/users/settings manage themeMode, distanceUnit, and autoSyncEnabled', async () => {
    mockUserSettingFindUnique.mockResolvedValue({
      themeMode: 'SYSTEM',
      locale: 'en',
      distanceUnit: 'KM',
      autoSyncEnabled: true,
      updatedAt: new Date('2026-12-01T00:00:00.000Z'),
    });

    const getRes = await request(app)
      .get('/api/users/settings')
      .set('Authorization', `Bearer ${validToken}`);

    expect(getRes.status).toBe(200);
    expect(getRes.body.settings.themeMode).toBe('SYSTEM');

    mockUserSettingUpsert.mockResolvedValue({
      themeMode: 'DARK',
      locale: 'en',
      distanceUnit: 'MI',
      autoSyncEnabled: false,
      updatedAt: new Date('2026-12-01T09:00:00.000Z'),
    });

    const putRes = await request(app)
      .put('/api/users/settings')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        themeMode: 'DARK',
        distanceUnit: 'MI',
        autoSyncEnabled: false,
      });

    expect(putRes.status).toBe(200);
    expect(putRes.body.settings).toMatchObject({
      themeMode: 'DARK',
      distanceUnit: 'MI',
      autoSyncEnabled: false,
    });
  });

  it('GET & PUT /api/users/consents support revoking AI_PROCESSING consent', async () => {
    mockConsentFindMany.mockResolvedValue([]);
    const listRes = await request(app)
      .get('/api/users/consents')
      .set('Authorization', `Bearer ${validToken}`);

    expect(listRes.status).toBe(200);
    expect(listRes.body.consents).toHaveLength(5);

    const revokedAt = new Date('2026-12-01T10:00:00.000Z');
    mockConsentCreate.mockResolvedValue({
      consentType: 'AI_PROCESSING',
      granted: false,
      policyVersion: '2026.1',
      grantedAt: revokedAt,
      revokedAt,
    });

    const updateRes = await request(app)
      .put('/api/users/consents')
      .set('Authorization', `Bearer ${validToken}`)
      .send({
        consentType: 'AI_PROCESSING',
        granted: false,
      });

    expect(updateRes.status).toBe(200);
    expect(updateRes.body.consent).toMatchObject({
      consentType: 'AI_PROCESSING',
      granted: false,
    });
  });

  it('DELETE /api/users/me soft-deletes account and revokes tokens', async () => {
    mockTransaction.mockResolvedValue([{}, { count: 2 }]);

    const res = await request(app)
      .delete('/api/users/me')
      .set('Authorization', `Bearer ${validToken}`);

    expect(res.status).toBe(200);
    expect(mockTransaction).toHaveBeenCalledTimes(1);
  });
});
