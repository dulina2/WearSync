import cors from 'cors';
import express from 'express';
import helmet from 'helmet';
import morgan from 'morgan';
import swaggerUi from 'swagger-ui-express';

import { env } from './config/env';
import { openApiSpec } from './docs/openapi';
import { errorHandler, notFoundHandler } from './middleware/errorHandler';
import { apiRateLimiter } from './middleware/rateLimiter';
import { activityRouter } from './routes/activity.routes';
import { authRouter } from './routes/auth.routes';
import { deviceRouter } from './routes/device.routes';
import { goalsRouter } from './routes/goals.routes';
import { healthRouter } from './routes/health.routes';
import { insightsRouter } from './routes/insights.routes';
import { metricsRouter } from './routes/metrics.routes';
import { notificationsRouter } from './routes/notifications.routes';
import { syncRouter } from './routes/sync.routes';
import { userRouter } from './routes/user.routes';

export function createApp(): express.Application {
  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', 1);

  const allowedOrigins = env.CORS_ORIGIN.split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);

  app.use(helmet());
  app.use(
    cors({
      origin: allowedOrigins.length > 0 ? allowedOrigins : false,
      credentials: true,
      methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
      allowedHeaders: ['Content-Type', 'Authorization'],
    }),
  );
  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: false }));

  if (env.NODE_ENV !== 'test') {
    app.use(morgan('combined'));
  }

  app.use('/api', apiRateLimiter);
  app.use('/api/health', healthRouter);
  app.use('/api/auth', authRouter);
  app.use('/api/users', userRouter);
  app.use('/api/activity', activityRouter);
  app.use('/api/devices', deviceRouter);
  app.use('/api/sync', syncRouter);
  app.use('/api/metrics', metricsRouter);
  app.use('/api/goals', goalsRouter);
  app.use('/api/notifications', notificationsRouter);
  app.use('/api/insights', insightsRouter);

  app.get('/api/docs.json', (_req, res) => {
    res.status(200).json(openApiSpec);
  });
  app.use('/api/docs', swaggerUi.serve, swaggerUi.setup(openApiSpec));

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}
