import type { NextFunction, Request, Response } from 'express';

import { notificationsService } from '../services/notifications.service';
import { ApiError } from '../utils/apiError';

export const notificationsController = {
  async list(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const unreadOnly = String(req.query.unreadOnly ?? 'false') === 'true';
      const limit = Number(req.query.limit ?? 30);

      const data = await notificationsService.listNotifications(userId, {
        unreadOnly,
        limit: Number.isFinite(limit) && limit > 0 ? limit : 30,
      });
      res.status(200).json({ success: true, ...data });
    } catch (error) {
      next(error);
    }
  },

  async markRead(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const notification = await notificationsService.markAsRead(
        userId,
        String(req.params.id),
      );
      res.status(200).json({ success: true, notification });
    } catch (error) {
      next(error);
    }
  },

  async markAllRead(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const result = await notificationsService.markAllAsRead(userId);
      res.status(200).json({ success: true, ...result });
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
      const settings = await notificationsService.getSettings(userId);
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
      const settings = await notificationsService.updateSettings(userId, req.body);
      res.status(200).json({ success: true, settings });
    } catch (error) {
      next(error);
    }
  },
};
