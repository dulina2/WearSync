import type { NextFunction, Request, Response } from 'express';

import { insightsService } from '../services/insights.service';
import { ApiError } from '../utils/apiError';

export const insightsController = {
  async getDashboard(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const data = await insightsService.getDashboardInsights(userId);
      res.status(200).json({ success: true, ...data });
    } catch (error) {
      next(error);
    }
  },

  async generateSummary(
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
      const insight = await insightsService.generateSummary(
        userId,
        req.body.periodType,
      );
      res.status(201).json({ success: true, insight });
    } catch (error) {
      next(error);
    }
  },

  async getConversation(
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
      const conversation = await insightsService.getConversation(
        userId,
        String(req.params.id),
      );
      res.status(200).json({ success: true, conversation });
    } catch (error) {
      next(error);
    }
  },

  async sendChatMessage(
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
      const result = await insightsService.sendChatMessage(userId, req.body);
      res.status(201).json({ success: true, ...result });
    } catch (error) {
      next(error);
    }
  },

  async deleteConversation(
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
      await insightsService.deleteConversation(userId, String(req.params.id));
      res.status(200).json({ success: true, deleted: true });
    } catch (error) {
      next(error);
    }
  },
};
