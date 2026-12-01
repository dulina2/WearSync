import { z } from 'zod';

export const deviceProtocolEnum = z.enum([
  'BLE',
  'HEALTH_CONNECT',
  'HEALTHKIT',
  'SDK',
  'DEMO',
]);

export const deviceStatusEnum = z.enum([
  'CONNECTED',
  'CONNECTING',
  'DISCONNECTED',
  'PAIRING',
  'SYNCHRONIZING',
  'FAILED',
  'UNSUPPORTED',
]);

export const deviceIdParamSchema = z.object({
  id: z.string().min(1, 'Device ID is required'),
});

export const createDeviceBodySchema = z.object({
  name: z.string().trim().min(1).max(120),
  manufacturer: z.string().trim().min(1).max(120),
  model: z.string().trim().min(1).max(120),
  hardwareIdentifier: z.string().trim().min(2).max(128),
  protocol: deviceProtocolEnum,
  status: deviceStatusEnum.optional(),
  batteryLevel: z.number().int().min(0).max(100).nullable().optional(),
  firmwareVersion: z.string().trim().max(64).nullable().optional(),
});

export const updateDeviceBodySchema = z.object({
  name: z.string().trim().min(1).max(120).optional(),
  status: deviceStatusEnum.optional(),
  batteryLevel: z.number().int().min(0).max(100).nullable().optional(),
  firmwareVersion: z.string().trim().max(64).nullable().optional(),
});

export const syncDeviceBodySchema = z.object({
  dataSource: z
    .enum(['BLE_GATT', 'HEALTH_CONNECT', 'HEALTHKIT', 'MANUFACTURER_SDK', 'MANUAL', 'DEMO'])
    .optional(),
  recordsSynced: z.number().int().min(0).optional(),
  status: z.enum(['SUCCESS', 'PARTIAL', 'FAILED']).optional(),
  errorDetail: z.string().max(1000).optional(),
});
