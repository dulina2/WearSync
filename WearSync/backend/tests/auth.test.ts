import request from 'supertest';
import bcrypt from 'bcrypt';

// Mock Prisma database client before importing app
const mockUserFindUnique = jest.fn();
const mockUserFindFirst = jest.fn();
const mockUserCreate = jest.fn();
const mockUserUpdate = jest.fn();
const mockProfileUpdate = jest.fn();
const mockRefreshCreate = jest.fn();
const mockRefreshFindUnique = jest.fn();
const mockRefreshUpdate = jest.fn();
const mockRefreshUpdateMany = jest.fn();
const mockTransaction = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findUnique: (...args: unknown[]) => mockUserFindUnique(...args),
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
      create: (...args: unknown[]) => mockUserCreate(...args),
      update: (...args: unknown[]) => mockUserUpdate(...args),
    },
    userProfile: {
      update: (...args: unknown[]) => mockProfileUpdate(...args),
    },
    refreshToken: {
      create: (...args: unknown[]) => mockRefreshCreate(...args),
      findUnique: (...args: unknown[]) => mockRefreshFindUnique(...args),
      update: (...args: unknown[]) => mockRefreshUpdate(...args),
      updateMany: (...args: unknown[]) => mockRefreshUpdateMany(...args),
    },
    $transaction: (...args: unknown[]) => mockTransaction(...args),
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import {
  hashToken,
  signAccessToken,
  signPasswordResetToken,
  signRefreshToken,
} from '../src/utils/jwt';

describe('Phase 8 Authentication & User Endpoints', () => {
  const app = createApp();

  beforeEach(() => {
    jest.clearAllMocks();
  });

  it('POST /api/auth/register rejects missing privacy consent', async () => {
    const res = await request(app).post('/api/auth/register').send({
      fullName: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'Password1!',
      privacyConsentAccepted: false,
    });

    expect(res.status).toBe(400);
    expect(res.body.success).toBe(false);
    expect(res.body.error.code).toBe('BAD_REQUEST');
  });

  it('POST /api/auth/register creates user and returns access + refresh tokens', async () => {
    mockUserFindUnique.mockResolvedValue(null);
    mockUserCreate.mockResolvedValue({
      id: 'user-123',
      email: 'alex@example.com',
      role: 'USER',
      isEmailVerified: false,
      profile: {
        fullName: 'Alex Morgan',
        timezone: 'UTC',
        avatarUrl: null,
      },
    });
    mockRefreshCreate.mockResolvedValue({ id: 'rt-1' });

    const res = await request(app).post('/api/auth/register').send({
      fullName: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'Password1!',
      privacyConsentAccepted: true,
    });

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.user.email).toBe('alex@example.com');
    expect(typeof res.body.tokens.accessToken).toBe('string');
    expect(typeof res.body.tokens.refreshToken).toBe('string');
    expect(res.body.user.passwordHash).toBeUndefined();
  });

  it('POST /api/auth/login verifies bcrypt password and issues tokens', async () => {
    const hashed = await bcrypt.hash('Password1!', 4);
    mockUserFindFirst.mockResolvedValue({
      id: 'user-123',
      email: 'alex@example.com',
      passwordHash: hashed,
      role: 'USER',
      isEmailVerified: true,
      deletedAt: null,
      profile: {
        fullName: 'Alex Morgan',
        timezone: 'UTC',
        avatarUrl: null,
      },
    });
    mockRefreshCreate.mockResolvedValue({ id: 'rt-2' });

    const res = await request(app).post('/api/auth/login').send({
      email: 'alex@example.com',
      password: 'Password1!',
    });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.tokens.accessToken).toBeTruthy();
  });

  it('POST /api/auth/refresh rotates refresh token when valid', async () => {
    const { token } = signRefreshToken('user-123');
    mockRefreshFindUnique.mockResolvedValue({
      id: 'rt-2',
      userId: 'user-123',
      tokenHash: hashToken(token),
      revokedAt: null,
      expiresAt: new Date(Date.now() + 60_000),
      user: {
        id: 'user-123',
        email: 'alex@example.com',
        role: 'USER',
        deletedAt: null,
      },
    });
    mockRefreshUpdate.mockResolvedValue({});
    mockRefreshCreate.mockResolvedValue({});

    const res = await request(app).post('/api/auth/refresh').send({
      refreshToken: token,
    });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(mockRefreshUpdate).toHaveBeenCalledTimes(1);
    expect(typeof res.body.tokens.accessToken).toBe('string');
  });

  it('GET /api/users/me rejects unauthenticated requests with 401', async () => {
    const res = await request(app).get('/api/users/me');
    expect(res.status).toBe(401);
    expect(res.body.error.code).toBe('UNAUTHORIZED');
  });

  it('GET /api/users/me returns profile for authenticated Bearer token', async () => {
    const access = signAccessToken({
      sub: 'user-123',
      email: 'alex@example.com',
      role: 'USER',
    });

    mockUserFindFirst
      .mockResolvedValueOnce({ id: 'user-123', email: 'alex@example.com', role: 'USER' })
      .mockResolvedValueOnce({
        id: 'user-123',
        email: 'alex@example.com',
        isEmailVerified: true,
        createdAt: new Date().toISOString(),
        profile: {
          fullName: 'Alex Morgan',
          avatarUrl: null,
          dateOfBirth: null,
          timezone: 'America/Los_Angeles',
        },
      });

    const res = await request(app)
      .get('/api/users/me')
      .set('Authorization', `Bearer ${access}`);

    expect(res.status).toBe(200);
    expect(res.body.user.fullName).toBe('Alex Morgan');
    expect(res.body.user.timezone).toBe('America/Los_Angeles');
  });

  it('POST /api/auth/refresh rejects revoked refresh tokens with 401', async () => {
    const { token } = signRefreshToken('user-123');
    mockRefreshFindUnique.mockResolvedValue({
      id: 'rt-revoked',
      userId: 'user-123',
      tokenHash: hashToken(token),
      revokedAt: new Date(),
      expiresAt: new Date(Date.now() + 60_000),
      user: {
        id: 'user-123',
        email: 'alex@example.com',
        role: 'USER',
        deletedAt: null,
      },
    });

    const res = await request(app).post('/api/auth/refresh').send({
      refreshToken: token,
    });

    expect(res.status).toBe(401);
    expect(res.body.error.code).toBe('UNAUTHORIZED');
  });

  it('POST /api/auth/logout revokes provided refresh token', async () => {
    mockRefreshUpdateMany.mockResolvedValue({ count: 1 });
    const res = await request(app).post('/api/auth/logout').send({
      refreshToken: 'sample-refresh-token-value',
    });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(mockRefreshUpdateMany).toHaveBeenCalledTimes(1);
  });

  it('POST /api/auth/forgot-password returns generic message for unknown email and token for known active user', async () => {
    mockUserFindFirst.mockResolvedValueOnce(null);
    const unknownRes = await request(app).post('/api/auth/forgot-password').send({
      email: 'missing@example.com',
    });
    expect(unknownRes.status).toBe(200);
    expect(unknownRes.body.devResetToken).toBeUndefined();

    mockUserFindFirst.mockResolvedValueOnce({
      id: 'user-123',
      email: 'alex@example.com',
    });
    const knownRes = await request(app).post('/api/auth/forgot-password').send({
      email: 'alex@example.com',
    });
    expect(knownRes.status).toBe(200);
    expect(typeof knownRes.body.devResetToken).toBe('string');
  });

  it('POST /api/auth/reset-password rejects soft-deleted accounts and updates active accounts', async () => {
    const resetToken = signPasswordResetToken('user-123', 'alex@example.com');

    mockUserFindFirst.mockResolvedValueOnce(null);
    const deletedRes = await request(app).post('/api/auth/reset-password').send({
      token: resetToken,
      newPassword: 'NewPassword1!',
    });
    expect(deletedRes.status).toBe(400);

    mockUserFindFirst.mockResolvedValueOnce({ id: 'user-123' });
    mockUserUpdate.mockResolvedValueOnce({ id: 'user-123' });
    mockRefreshUpdateMany.mockResolvedValueOnce({ count: 2 });

    const okRes = await request(app).post('/api/auth/reset-password').send({
      token: resetToken,
      newPassword: 'NewPassword1!',
    });
    expect(okRes.status).toBe(200);
    expect(okRes.body.success).toBe(true);
    expect(mockUserUpdate).toHaveBeenCalledTimes(1);
    expect(mockRefreshUpdateMany).toHaveBeenCalledTimes(1);
  });
});
