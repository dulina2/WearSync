import { Router } from 'express';

import { syncController } from '../controllers/sync.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import { syncBatchBodySchema, syncLogsQuerySchema } from '../validators/sync.validator';

const router = Router();

router.use(requireAuth);

router.post(
  '/batch',
  validateRequest({ body: syncBatchBodySchema }),
  syncController.ingestBatch,
);

router.get(
  '/logs',
  validateRequest({ query: syncLogsQuerySchema }),
  syncController.listLogs,
);

export const syncRouter = router;
