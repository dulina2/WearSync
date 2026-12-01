import type { NextFunction, Request, Response } from 'express';

import { wearableSyncService } from '../services/wearableSync.service';
import { ApiError } from '../utils/apiError';

export const syncController = {
  async ingestBatch(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const result = await wearableSyncService.ingestBatch(userId, req.body);
      res.status(200).json({ success: true, ...result });
    } catch (error) {
      next(error);
    }
  },

  async listLogs(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }

      const limit = Number(req.query.limit ?? 20);
      const deviceId =
        typeof req.query.deviceId === 'string' ? req.query.deviceId : undefined;

      const logs = await wearableSyncService.listSyncLogs(userId, {
        deviceId,
        limit: Number.isFinite(limit) ? limit : 20,
      });
      res.status(200).json({ success: true, logs });
    } catch (error) {
      next(error);
    }
  },
};
