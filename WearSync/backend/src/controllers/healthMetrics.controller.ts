import { DataSource } from '@prisma/client';
import type { NextFunction, Request, Response } from 'express';

import { healthMetricsService } from '../services/healthMetrics.service';
import { ApiError } from '../utils/apiError';

function parseDataSource(raw: unknown): DataSource | undefined {
  if (typeof raw === 'string' && Object.values(DataSource).includes(raw as DataSource)) {
    return raw as DataSource;
  }
  return undefined;
}

export const healthMetricsController = {
  async getHeartRate(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const days = Number(req.query.days ?? 7);
      const summary = await healthMetricsService.getHeartRateSummary(userId, {
        days: Number.isFinite(days) && days > 0 ? days : 7,
        dataSource: parseDataSource(req.query.dataSource),
      });
      res.status(200).json({ success: true, summary });
    } catch (error) {
      next(error);
    }
  },

  async createManualHeartRate(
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

      const record = await healthMetricsService.createManualHeartRate(userId, req.body);
      res.status(201).json({ success: true, record });
    } catch (error) {
      next(error);
    }
  },

  async getSleep(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const days = Number(req.query.days ?? 7);
      const summary = await healthMetricsService.getSleepSummary(userId, {
        days: Number.isFinite(days) && days > 0 ? days : 7,
        dataSource: parseDataSource(req.query.dataSource),
      });
      res.status(200).json({ success: true, summary });
    } catch (error) {
      next(error);
    }
  },

  async createManualSleep(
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

      const record = await healthMetricsService.createManualSleep(userId, req.body);
      res.status(201).json({ success: true, record });
    } catch (error) {
      next(error);
    }
  },
};
