import { Router } from 'express';

import { insightsController } from '../controllers/insights.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import {
  conversationIdParamSchema,
  generateInsightSummarySchema,
  sendInsightChatSchema,
} from '../validators/insights.validator';

const router = Router();

router.use(requireAuth);

router.get('/', insightsController.getDashboard);
router.post(
  '/summary',
  validateRequest({ body: generateInsightSummarySchema }),
  insightsController.generateSummary,
);
router.get(
  '/conversations/:id',
  validateRequest({ params: conversationIdParamSchema }),
  insightsController.getConversation,
);
router.post(
  '/chat',
  validateRequest({ body: sendInsightChatSchema }),
  insightsController.sendChatMessage,
);
router.delete(
  '/conversations/:id',
  validateRequest({ params: conversationIdParamSchema }),
  insightsController.deleteConversation,
);

export const insightsRouter = router;
