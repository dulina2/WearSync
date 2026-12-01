import { DataSource } from '@prisma/client';
import type { NextFunction, Request, Response } from 'express';

import { activityTrackingService } from '../services/activityTracking.service';
import { ApiError } from '../utils/apiError';

export const activityTrackingController = {
  async listHistory(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const page = Number(req.query.page ?? 1);
      const limit = Number(req.query.limit ?? 20);
      const startDate =
        typeof req.query.startDate === 'string' ? req.query.startDate : undefined;
      const endDate =
        typeof req.query.endDate === 'string' ? req.query.endDate : undefined;
      const rawSource =
        typeof req.query.dataSource === 'string' ? req.query.dataSource : undefined;

      const dataSource =
        rawSource && Object.values(DataSource).includes(rawSource as DataSource)
          ? (rawSource as DataSource)
          : undefined;

      const result = await activityTrackingService.listHistory(userId, {
        page: Number.isFinite(page) && page > 0 ? page : 1,
        limit: Number.isFinite(limit) && limit > 0 ? limit : 20,
        startDate,
        endDate,
        dataSource,
      });

      res.status(200).json({ success: true, ...result });
    } catch (error) {
      next(error);
    }
  },

  async getById(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const record = await activityTrackingService.getById(
        userId,
        String(req.params.id),
      );
      res.status(200).json({ success: true, record });
    } catch (error) {
      next(error);
    }
  },

  async createManual(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const record = await activityTrackingService.createManualActivity(
        userId,
        req.body,
      );
      res.status(201).json({ success: true, record });
    } catch (error) {
      next(error);
    }
  },

  async remove(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      await activityTrackingService.deleteActivityRecord(
        userId,
        String(req.params.id),
      );
      res.status(200).json({ success: true, message: 'Activity record deleted' });
    } catch (error) {
      next(error);
    }
  },

  async listWorkouts(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const page = Number(req.query.page ?? 1);
      const limit = Number(req.query.limit ?? 20);
      const result = await activityTrackingService.listWorkouts(
        userId,
        Number.isFinite(page) && page > 0 ? page : 1,
        Number.isFinite(limit) && limit > 0 ? limit : 20,
      );
      res.status(200).json({ success: true, ...result });
    } catch (error) {
      next(error);
    }
  },

  async createWorkout(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const workout = await activityTrackingService.createManualWorkout(
        userId,
        req.body,
      );
      res.status(201).json({ success: true, workout });
    } catch (error) {
      next(error);
    }
  },
};
