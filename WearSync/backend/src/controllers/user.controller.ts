import type { NextFunction, Request, Response } from 'express';

import { prisma } from '../config/database';
import { userPreferencesService } from '../services/userPreferences.service';
import { ApiError } from '../utils/apiError';

export const userController = {
  async getMe(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const user = await prisma.user.findFirst({
        where: { id: userId, deletedAt: null },
        select: {
          id: true,
          email: true,
          isEmailVerified: true,
          createdAt: true,
          profile: {
            select: {
              fullName: true,
              avatarUrl: true,
              dateOfBirth: true,
              heightCm: true,
              weightKg: true,
              timezone: true,
            },
          },
        },
      });

      if (!user) {
        next(ApiError.notFound('User not found'));
        return;
      }

      res.status(200).json({
        success: true,
        user: {
          id: user.id,
          email: user.email,
          isEmailVerified: user.isEmailVerified,
          fullName: user.profile?.fullName ?? '',
          avatarUrl: user.profile?.avatarUrl ?? null,
          dateOfBirth: user.profile?.dateOfBirth ?? null,
          heightCm: user.profile?.heightCm ? Number(user.profile.heightCm) : null,
          weightKg: user.profile?.weightKg ? Number(user.profile.weightKg) : null,
          timezone: user.profile?.timezone ?? 'UTC',
          createdAt: user.createdAt,
        },
      });
    } catch (error) {
      next(error);
    }
  },

  async updateMe(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const { fullName, timezone, avatarUrl, dateOfBirth, heightCm, weightKg } =
        req.body;
      const updated = await prisma.userProfile.update({
        where: { userId },
        data: {
          ...(fullName !== undefined ? { fullName } : {}),
          ...(timezone !== undefined ? { timezone } : {}),
          ...(avatarUrl !== undefined ? { avatarUrl } : {}),
          ...(heightCm !== undefined ? { heightCm } : {}),
          ...(weightKg !== undefined ? { weightKg } : {}),
          ...(dateOfBirth !== undefined
            ? {
                dateOfBirth: dateOfBirth
                  ? new Date(`${dateOfBirth}T00:00:00.000Z`)
                  : null,
              }
            : {}),
        },
      });

      res.status(200).json({
        success: true,
        profile: updated,
      });
    } catch (error) {
      next(error);
    }
  },

  async getSettings(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const settings = await userPreferencesService.getSettings(userId);
      res.status(200).json({ success: true, settings });
    } catch (error) {
      next(error);
    }
  },

  async updateSettings(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const settings = await userPreferencesService.updateSettings(userId, req.body);
      res.status(200).json({ success: true, settings });
    } catch (error) {
      next(error);
    }
  },

  async listConsents(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const consents = await userPreferencesService.listConsents(userId);
      res.status(200).json({ success: true, consents });
    } catch (error) {
      next(error);
    }
  },

  async updateConsent(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const consent = await userPreferencesService.updateConsent(userId, req.body);
      res.status(200).json({ success: true, consent });
    } catch (error) {
      next(error);
    }
  },

  async deleteMe(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const now = new Date();
      await prisma.$transaction([
        prisma.user.update({
          where: { id: userId },
          data: { deletedAt: now },
        }),
        prisma.refreshToken.updateMany({
          where: { userId, revokedAt: null },
          data: { revokedAt: now },
        }),
      ]);

      res.status(200).json({
        success: true,
        message: 'Account deleted and active sessions revoked',
      });
    } catch (error) {
      next(error);
    }
  },
};
