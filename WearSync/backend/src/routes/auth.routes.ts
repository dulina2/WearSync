import { Router } from 'express';

import { authController } from '../controllers/auth.controller';
import { authRateLimiter } from '../middleware/rateLimiter';
import { validateRequest } from '../middleware/validateRequest';
import {
  forgotPasswordBodySchema,
  loginBodySchema,
  logoutBodySchema,
  refreshBodySchema,
  registerBodySchema,
  resetPasswordBodySchema,
} from '../validators/auth.validator';

const router = Router();

router.use(authRateLimiter);

router.post('/register', validateRequest({ body: registerBodySchema }), authController.register);
router.post('/login', validateRequest({ body: loginBodySchema }), authController.login);
router.post('/refresh', validateRequest({ body: refreshBodySchema }), authController.refresh);
router.post('/logout', validateRequest({ body: logoutBodySchema }), authController.logout);
router.post(
  '/forgot-password',
  validateRequest({ body: forgotPasswordBodySchema }),
  authController.forgotPassword,
);
router.post(
  '/reset-password',
  validateRequest({ body: resetPasswordBodySchema }),
  authController.resetPassword,
);

export const authRouter = router;
