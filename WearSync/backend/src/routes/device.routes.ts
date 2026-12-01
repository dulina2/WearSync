import { Router } from 'express';

import { deviceController } from '../controllers/device.controller';
import { requireAuth } from '../middleware/authMiddleware';
import { validateRequest } from '../middleware/validateRequest';
import {
  createDeviceBodySchema,
  deviceIdParamSchema,
  syncDeviceBodySchema,
  updateDeviceBodySchema,
} from '../validators/device.validator';

const router = Router();

router.use(requireAuth);

router.get('/', deviceController.list);
router.post('/', validateRequest({ body: createDeviceBodySchema }), deviceController.create);
router.get('/:id', validateRequest({ params: deviceIdParamSchema }), deviceController.getById);
router.put(
  '/:id',
  validateRequest({ params: deviceIdParamSchema, body: updateDeviceBodySchema }),
  deviceController.update,
);
router.delete('/:id', validateRequest({ params: deviceIdParamSchema }), deviceController.remove);
router.post(
  '/:id/disconnect',
  validateRequest({ params: deviceIdParamSchema }),
  deviceController.disconnect,
);
router.post(
  '/:id/sync',
  validateRequest({ params: deviceIdParamSchema, body: syncDeviceBodySchema }),
  deviceController.sync,
);

export const deviceRouter = router;
