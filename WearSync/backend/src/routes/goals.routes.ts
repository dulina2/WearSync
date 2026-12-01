import { Router } from 'express';

import { goalsController } from '../controllers/goals.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import {
  createGoalSchema,
  goalIdParamSchema,
  updateGoalSchema,
} from '../validators/goals.validator';

const router = Router();

router.use(requireAuth);

router.get('/', goalsController.list);
router.post(
  '/',
  validateRequest({ body: createGoalSchema }),
  goalsController.create,
);
router.put(
  '/:id',
  validateRequest({ params: goalIdParamSchema, body: updateGoalSchema }),
  goalsController.update,
);
router.delete(
  '/:id',
  validateRequest({ params: goalIdParamSchema }),
  goalsController.remove,
);

export const goalsRouter = router;
