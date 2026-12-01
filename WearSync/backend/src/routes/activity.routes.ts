import { Router } from 'express';

import { activitySummaryController } from '../controllers/activitySummary.controller';
import { activityTrackingController } from '../controllers/activityTracking.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import {
  activityHistoryQuerySchema,
  activityIdParamSchema,
  createManualActivityBodySchema,
  createWorkoutBodySchema,
  summaryDateQuerySchema,
} from '../validators/activity.validator';

const router = Router();

router.use(requireAuth);

router.get(
  '/daily',
  validateRequest({ query: summaryDateQuerySchema }),
  activitySummaryController.getDaily,
);
router.get(
  '/weekly',
  validateRequest({ query: summaryDateQuerySchema }),
  activitySummaryController.getWeekly,
);
router.get(
  '/monthly',
  validateRequest({ query: summaryDateQuerySchema }),
  activitySummaryController.getMonthly,
);

router.get(
  '/history',
  validateRequest({ query: activityHistoryQuerySchema }),
  activityTrackingController.listHistory,
);
router.post(
  '/manual',
  validateRequest({ body: createManualActivityBodySchema }),
  activityTrackingController.createManual,
);

router.get(
  '/workouts',
  validateRequest({ query: activityHistoryQuerySchema }),
  activityTrackingController.listWorkouts,
);
router.post(
  '/workouts',
  validateRequest({ body: createWorkoutBodySchema }),
  activityTrackingController.createWorkout,
);

router.get(
  '/:id',
  validateRequest({ params: activityIdParamSchema }),
  activityTrackingController.getById,
);
router.delete(
  '/:id',
  validateRequest({ params: activityIdParamSchema }),
  activityTrackingController.remove,
);

export const activityRouter = router;
