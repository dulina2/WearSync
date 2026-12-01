import type { NextFunction, Request, Response } from 'express';

import { activitySummaryService } from '../services/activitySummary.service';
import { ApiError } from '../utils/apiError';

export const activitySummaryController = {
  async getDaily(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const dateParam = typeof req.query.date === 'string' ? req.query.date : undefined;
      const summary = await activitySummaryService.getSummary(userId, 'daily', dateParam);
      res.status(200).json({ success: true, summary });
    } catch (error) {
      next(error);
    }
  },

  async getWeekly(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const dateParam = typeof req.query.date === 'string' ? req.query.date : undefined;
      const summary = await activitySummaryService.getSummary(userId, 'weekly', dateParam);
      res.status(200).json({ success: true, summary });
    } catch (error) {
      next(error);
    }
  },

  async getMonthly(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const dateParam = typeof req.query.date === 'string' ? req.query.date : undefined;
      const summary = await activitySummaryService.getSummary(userId, 'monthly', dateParam);
      res.status(200).json({ success: true, summary });
    } catch (error) {
      next(error);
    }
  },
};
