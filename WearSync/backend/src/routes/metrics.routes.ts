import { Router } from 'express';

import { healthMetricsController } from '../controllers/healthMetrics.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import {
  createManualHeartRateSchema,
  createManualSleepSchema,
  metricsRangeQuerySchema,
} from '../validators/healthMetrics.validator';

const router = Router();

router.use(requireAuth);

router.get(
  '/heart-rate',
  validateRequest({ query: metricsRangeQuerySchema }),
  healthMetricsController.getHeartRate,
);
router.post(
  '/heart-rate/manual',
  validateRequest({ body: createManualHeartRateSchema }),
  healthMetricsController.createManualHeartRate,
);

router.get(
  '/sleep',
  validateRequest({ query: metricsRangeQuerySchema }),
  healthMetricsController.getSleep,
);
router.post(
  '/sleep/manual',
  validateRequest({ body: createManualSleepSchema }),
  healthMetricsController.createManualSleep,
);

export const metricsRouter = router;
