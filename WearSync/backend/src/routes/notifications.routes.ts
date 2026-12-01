import { Router } from 'express';

import { notificationsController } from '../controllers/notifications.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import {
  listNotificationsQuerySchema,
  notificationIdParamSchema,
  updateNotificationSettingsSchema,
} from '../validators/notifications.validator';

const router = Router();

router.use(requireAuth);

router.get(
  '/',
  validateRequest({ query: listNotificationsQuerySchema }),
  notificationsController.list,
);
router.post('/read-all', notificationsController.markAllRead);
router.post(
  '/:id/read',
  validateRequest({ params: notificationIdParamSchema }),
  notificationsController.markRead,
);
router.get('/settings', notificationsController.getSettings);
router.put(
  '/settings',
  validateRequest({ body: updateNotificationSettingsSchema }),
  notificationsController.updateSettings,
);

export const notificationsRouter = router;
