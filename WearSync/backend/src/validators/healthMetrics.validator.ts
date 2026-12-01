import { DataSource, HeartRateContext } from '@prisma/client';
import { z } from 'zod';

export const metricsRangeQuerySchema = z.object({
  days: z.coerce.number().int().min(1).max(90).default(7),
  dataSource: z.nativeEnum(DataSource).optional(),
});

export const createManualHeartRateSchema = z.object({
  bpm: z.number().int().min(25).max(250),
  measurementContext: z
    .nativeEnum(HeartRateContext)
    .default(HeartRateContext.UNSPECIFIED),
  measuredAt: z.string().datetime(),
});

export const createManualSleepSchema = z
  .object({
    sleepStartAt: z.string().datetime(),
    sleepEndAt: z.string().datetime(),
    deepMinutes: z.number().int().min(0).max(1440).nullable().optional(),
    lightMinutes: z.number().int().min(0).max(1440).nullable().optional(),
    remMinutes: z.number().int().min(0).max(1440).nullable().optional(),
    awakeMinutes: z.number().int().min(0).max(1440).nullable().optional(),
  })
  .refine((data) => new Date(data.sleepEndAt) > new Date(data.sleepStartAt), {
    message: 'sleepEndAt must be after sleepStartAt',
    path: ['sleepEndAt'],
  });
