import type { Request, Response } from 'express';

import { env } from '../config/env';

export function getHealthStatus(_req: Request, res: Response): void {
  res.status(200).json({
    success: true,
    service: 'wearsync-backend',
    environment: env.NODE_ENV,
    timestamp: new Date().toISOString(),
  });
}
