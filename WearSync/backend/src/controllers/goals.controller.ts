import type { NextFunction, Request, Response } from 'express';

import { goalsService } from '../services/goals.service';
import { ApiError } from '../utils/apiError';

export const goalsController = {
  async list(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const goals = await goalsService.listGoals(userId);
      res.status(200).json({ success: true, goals });
    } catch (error) {
      next(error);
    }
  },

  async create(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const goal = await goalsService.createGoal(userId, req.body);
      res.status(201).json({ success: true, goal });
    } catch (error) {
      next(error);
    }
  },

  async update(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const goal = await goalsService.updateGoal(
        userId,
        String(req.params.id),
        req.body,
      );
      res.status(200).json({ success: true, goal });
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
      await goalsService.deleteGoal(userId, String(req.params.id));
      res.status(200).json({ success: true, deleted: true });
    } catch (error) {
      next(error);
    }
  },
};
