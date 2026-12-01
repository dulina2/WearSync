import { GoalPeriod, GoalType } from '@prisma/client';
import { z } from 'zod';

const dateStringSchema = z
  .string()
  .refine((val) => !Number.isNaN(Date.parse(val)), 'Invalid date string');

export const goalIdParamSchema = z.object({
  id: z
    .string()
    .trim()
    .min(1)
    .max(64)
    .regex(/^[a-zA-Z0-9_-]+$/, 'Invalid goal identifier'),
});

export const createGoalSchema = z.object({
  goalType: z.nativeEnum(GoalType),
  targetValue: z.coerce.number().int().min(1).max(1000000),
  period: z.nativeEnum(GoalPeriod),
  isActive: z.boolean().optional().default(true),
  startsAt: dateStringSchema.optional(),
  endsAt: dateStringSchema.nullable().optional(),
});

export const updateGoalSchema = z
  .object({
    goalType: z.nativeEnum(GoalType).optional(),
    targetValue: z.coerce.number().int().min(1).max(1000000).optional(),
    period: z.nativeEnum(GoalPeriod).optional(),
    isActive: z.boolean().optional(),
    startsAt: dateStringSchema.optional(),
    endsAt: dateStringSchema.nullable().optional(),
  })
  .refine((data) => Object.keys(data).length > 0, {
    message: 'At least one field must be provided for update',
  });
