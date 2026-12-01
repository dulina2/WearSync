import { DataSource, HeartRateContext } from '@prisma/client';
import { z } from 'zod';

const ingestableDataSources = [
  DataSource.BLE_GATT,
  DataSource.HEALTH_CONNECT,
  DataSource.HEALTHKIT,
  DataSource.MANUFACTURER_SDK,
  DataSource.MANUAL,
] as const;

const activitySampleSchema = z.object({
  externalRecordId: z.string().trim().min(1).max(191),
  steps: z.number().int().min(0).max(250000),
  distanceMeters: z.number().min(0).max(500000),
  activeMinutes: z.number().int().min(0).max(1440),
  caloriesKcal: z.number().min(0).max(25000).nullable().optional(),
  recordedStartAt: z.string().datetime(),
  recordedEndAt: z.string().datetime(),
});

const heartRateSampleSchema = z.object({
  externalRecordId: z.string().trim().min(1).max(191),
  bpm: z.number().int().min(25).max(250),
  measurementContext: z.nativeEnum(HeartRateContext).optional(),
  measuredAt: z.string().datetime(),
});

const sleepSampleSchema = z.object({
  externalRecordId: z.string().trim().min(1).max(191),
  sleepStartAt: z.string().datetime(),
  sleepEndAt: z.string().datetime(),
  durationMinutes: z.number().int().min(1).max(1440),
  deepMinutes: z.number().int().min(0).max(1440).nullable().optional(),
  lightMinutes: z.number().int().min(0).max(1440).nullable().optional(),
  remMinutes: z.number().int().min(0).max(1440).nullable().optional(),
  awakeMinutes: z.number().int().min(0).max(1440).nullable().optional(),
});

const workoutSampleSchema = z.object({
  externalRecordId: z.string().trim().min(1).max(191),
  workoutType: z.string().trim().min(1).max(64),
  durationMinutes: z.number().int().min(1).max(1440),
  distanceMeters: z.number().min(0).max(500000).nullable().optional(),
  caloriesKcal: z.number().min(0).max(25000).nullable().optional(),
  avgHeartRate: z.number().int().min(25).max(250).nullable().optional(),
  startedAt: z.string().datetime(),
  endedAt: z.string().datetime(),
});

export const syncBatchBodySchema = z.object({
  deviceId: z.string().uuid().optional(),
  dataSource: z.enum(ingestableDataSources),
  activityRecords: z.array(activitySampleSchema).max(500).default([]),
  heartRateRecords: z.array(heartRateSampleSchema).max(1000).default([]),
  sleepRecords: z.array(sleepSampleSchema).max(100).default([]),
  workoutRecords: z.array(workoutSampleSchema).max(100).default([]),
});

export const syncLogsQuerySchema = z.object({
  deviceId: z.string().uuid().optional(),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});
