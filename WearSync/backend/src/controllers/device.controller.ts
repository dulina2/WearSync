import type { NextFunction, Request, Response } from 'express';

import { deviceService } from '../services/device.service';
import { ApiError } from '../utils/apiError';

export const deviceController = {
  async list(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const devices = await deviceService.listDevices(userId);
      res.status(200).json({ success: true, devices });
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
      const device = await deviceService.createDevice(userId, req.body);
      res.status(201).json({ success: true, device });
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
      const device = await deviceService.getDeviceById(userId, String(req.params.id));
      res.status(200).json({ success: true, device });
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
      const device = await deviceService.updateDevice(
        userId,
        String(req.params.id),
        req.body,
      );
      res.status(200).json({ success: true, device });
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
      await deviceService.deleteDevice(userId, String(req.params.id));
      res.status(200).json({ success: true, message: 'Device removed' });
    } catch (error) {
      next(error);
    }
  },

  async disconnect(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const device = await deviceService.disconnectDevice(userId, String(req.params.id));
      res.status(200).json({ success: true, device });
    } catch (error) {
      next(error);
    }
  },

  async sync(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const userId = req.user?.id;
      if (!userId) {
        next(ApiError.unauthorized());
        return;
      }
      const result = await deviceService.syncDevice(
        userId,
        String(req.params.id),
        req.body ?? {},
      );
      res.status(200).json({ success: true, ...result });
    } catch (error) {
      next(error);
    }
  },
};
