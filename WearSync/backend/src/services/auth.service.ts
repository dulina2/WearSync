import { ConsentType } from '@prisma/client';
import bcrypt from 'bcrypt';

import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';
import {
  hashToken,
  signAccessToken,
  signPasswordResetToken,
  signRefreshToken,
  verifyPasswordResetToken,
  verifyRefreshToken,
} from '../utils/jwt';
import { logger } from '../utils/logger';

const BCRYPT_ROUNDS = 12;

export interface SafeUserDto {
  id: string;
  email: string;
  fullName: string;
  timezone: string;
  isEmailVerified: boolean;
  avatarUrl: string | null;
}

export interface AuthResponseDto {
  user: SafeUserDto;
  tokens: {
    accessToken: string;
    refreshToken: string;
  };
}

export interface RegisterInput {
  fullName: string;
  email: string;
  password: string;
  privacyConsentAccepted: true;
  dateOfBirth?: string;
  timezone?: string;
}

function toSafeUser(user: {
  id: string;
  email: string;
  isEmailVerified: boolean;
  profile: { fullName: string; timezone: string; avatarUrl: string | null } | null;
}): SafeUserDto {
  return {
    id: user.id,
    email: user.email,
    fullName: user.profile?.fullName ?? '',
    timezone: user.profile?.timezone ?? 'UTC',
    isEmailVerified: user.isEmailVerified,
    avatarUrl: user.profile?.avatarUrl ?? null,
  };
}

async function issueSessionTokens(
  user: { id: string; email: string; role: 'USER' | 'ADMIN' },
  deviceInfo?: string,
): Promise<{ accessToken: string; refreshToken: string }> {
  const accessToken = signAccessToken({
    sub: user.id,
    email: user.email,
    role: user.role,
  });

  const { token: refreshToken, expiresAt } = signRefreshToken(user.id);
  await prisma.refreshToken.create({
    data: {
      userId: user.id,
      tokenHash: hashToken(refreshToken),
      deviceInfo: deviceInfo ?? null,
      expiresAt,
    },
  });

  return { accessToken, refreshToken };
}

export const authService = {
  async register(input: RegisterInput, deviceInfo?: string): Promise<AuthResponseDto> {
    const existing = await prisma.user.findUnique({
      where: { email: input.email },
      select: { id: true },
    });

    if (existing) {
      throw ApiError.conflict('An account with this email already exists');
    }

    const passwordHash = await bcrypt.hash(input.password, BCRYPT_ROUNDS);
    const dob = input.dateOfBirth ? new Date(`${input.dateOfBirth}T00:00:00.000Z`) : null;

    const createdUser = await prisma.user.create({
      data: {
        email: input.email,
        passwordHash,
        profile: {
          create: {
            fullName: input.fullName,
            dateOfBirth: dob,
            timezone: input.timezone ?? 'UTC',
          },
        },
        userSetting: { create: {} },
        notificationSetting: { create: {} },
        privacyConsents: {
          createMany: {
            data: [
              { consentType: ConsentType.TERMS, granted: true, policyVersion: '1.0' },
              { consentType: ConsentType.PRIVACY, granted: true, policyVersion: '1.0' },
            ],
          },
        },
      },
      include: {
        profile: true,
      },
    });

    const tokens = await issueSessionTokens(createdUser, deviceInfo);
    return {
      user: toSafeUser(createdUser),
      tokens,
    };
  },

  async login(
    email: string,
    password: string,
    deviceInfo?: string,
  ): Promise<AuthResponseDto> {
    const user = await prisma.user.findFirst({
      where: {
        email,
        deletedAt: null,
      },
      include: {
        profile: true,
      },
    });

    if (!user) {
      throw ApiError.unauthorized('Invalid email or password');
    }

    const validPassword = await bcrypt.compare(password, user.passwordHash);
    if (!validPassword) {
      throw ApiError.unauthorized('Invalid email or password');
    }

    const tokens = await issueSessionTokens(user, deviceInfo);
    return {
      user: toSafeUser(user),
      tokens,
    };
  },

  async refresh(rawRefreshToken: string, deviceInfo?: string): Promise<{
    accessToken: string;
    refreshToken: string;
  }> {
    let payload;
    try {
      payload = verifyRefreshToken(rawRefreshToken);
    } catch {
      throw ApiError.unauthorized('Invalid or expired refresh token');
    }

    const tokenHash = hashToken(rawRefreshToken);
    const stored = await prisma.refreshToken.findUnique({
      where: { tokenHash },
      include: { user: true },
    });

    if (
      !stored ||
      stored.revokedAt !== null ||
      stored.expiresAt <= new Date() ||
      stored.user.deletedAt !== null ||
      stored.userId !== payload.sub
    ) {
      throw ApiError.unauthorized('Refresh session has expired or been revoked');
    }

    // Rotate refresh token: revoke old token and issue new pair
    await prisma.refreshToken.update({
      where: { id: stored.id },
      data: { revokedAt: new Date() },
    });

    return issueSessionTokens(stored.user, deviceInfo);
  },

  async logout(rawRefreshToken?: string): Promise<void> {
    if (!rawRefreshToken) return;
    const tokenHash = hashToken(rawRefreshToken);
    await prisma.refreshToken.updateMany({
      where: { tokenHash, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  },

  async forgotPassword(email: string): Promise<{ message: string; devResetToken?: string }> {
    const user = await prisma.user.findFirst({
      where: { email, deletedAt: null },
      select: { id: true, email: true },
    });

    const genericMessage =
      'If an account exists for that email, password reset instructions have been issued.';

    if (!user) {
      return { message: genericMessage };
    }

    const resetToken = signPasswordResetToken(user.id, user.email);
    // In production, deliver resetToken via transactional email provider.
    logger.info('Password reset requested', { userId: user.id });

    return {
      message: genericMessage,
      ...(process.env.NODE_ENV === 'test' || process.env.NODE_ENV === 'development'
        ? { devResetToken: resetToken }
        : {}),
    };
  },

  async resetPassword(token: string, newPassword: string): Promise<void> {
    let payload;
    try {
      payload = verifyPasswordResetToken(token);
    } catch {
      throw ApiError.badRequest('Invalid or expired password reset token');
    }

    const activeUser = await prisma.user.findFirst({
      where: { id: payload.sub, deletedAt: null },
      select: { id: true },
    });
    if (!activeUser) {
      throw ApiError.badRequest('Invalid or expired password reset token');
    }

    const passwordHash = await bcrypt.hash(newPassword, BCRYPT_ROUNDS);

    await prisma.user.update({
      where: { id: activeUser.id },
      data: { passwordHash },
    });

    // Revoke all existing refresh sessions on password change
    await prisma.refreshToken.updateMany({
      where: { userId: payload.sub, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  },
};
