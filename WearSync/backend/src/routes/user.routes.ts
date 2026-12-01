import { Router } from 'express';

import { userController } from '../controllers/user.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import { updateProfileBodySchema } from '../validators/auth.validator';
import {
  updatePrivacyConsentSchema,
  updateUserSettingsSchema,
} from '../validators/user.validator';

const router = Router();

router.use(requireAuth);

router.get('/me', userController.getMe);
router.put('/me', validateRequest({ body: updateProfileBodySchema }), userController.updateMe);
router.delete('/me', userController.deleteMe);

router.get('/settings', userController.getSettings);
router.put(
  '/settings',
  validateRequest({ body: updateUserSettingsSchema }),
  userController.updateSettings,
);

router.get('/consents', userController.listConsents);
router.put(
  '/consents',
  validateRequest({ body: updatePrivacyConsentSchema }),
  userController.updateConsent,
);

export const userRouter = router;
