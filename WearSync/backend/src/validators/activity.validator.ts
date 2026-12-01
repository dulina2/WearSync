import { DataSource } from '@prisma/client';
import { z } from 'zod';

export const summaryDateQuerySchema = z.object({
  date: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'date must be formatted as YYYY-MM-DD')
    .optional(),
});

export const activityHistoryQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  startDate: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'startDate must be YYYY-MM-DD')
    .optional(),
  endDate: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'endDate must be YYYY-MM-DD')
    .optional(),
  dataSource: z.nativeEnum(DataSource).optional(),
});

export const activityIdParamSchema = z.object({
  id: z.string().trim().min(1),
});

export const createManualActivityBodySchema = z
  .object({
    steps: z.number().int().min(0).max(250000),
    distanceMeters: z.number().min(0).max(500000),
    activeMinutes: z.number().int().min(1).max(1440),
    caloriesKcal: z.number().min(0).max(25000).nullable().optional(),
    recordedStartAt: z.string().datetime(),
    recordedEndAt: z.string().datetime(),
  })
  .refine(
    (data) => new Date(data.recordedEndAt) >= new Date(data.recordedStartAt),
    {
      message: 'recordedEndAt must be on or after recordedStartAt',
      path: ['recordedEndAt'],
    },
  );

export const createWorkoutBodySchema = z
  .object({
    workoutType: z.string().trim().min(1).max(64),
    durationMinutes: z.number().int().min(1).max(1440),
    distanceMeters: z.number().min(0).max(500000).nullable().optional(),
    caloriesKcal: z.number().min(0).max(25000).nullable().optional(),
    avgHeartRate: z.number().int().min(25).max(250).nullable().optional(),
    startedAt: z.string().datetime(),
    endedAt: z.string().datetime(),
  })
  .refine((data) => new Date(data.endedAt) >= new Date(data.startedAt), {
    message: 'endedAt must be on or after startedAt',
    path: ['endedAt'],
  });
