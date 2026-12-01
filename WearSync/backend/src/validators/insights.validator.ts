import { InsightPeriodType } from '@prisma/client';
import { z } from 'zod';

const safeIdSchema = z
  .string()
  .trim()
  .min(1)
  .max(64)
  .regex(/^[a-zA-Z0-9_-]+$/, 'Invalid identifier');

export const conversationIdParamSchema = z.object({
  id: safeIdSchema,
});

export const generateInsightSummarySchema = z.object({
  periodType: z.nativeEnum(InsightPeriodType).default(InsightPeriodType.WEEKLY),
});

export const sendInsightChatSchema = z.object({
  conversationId: safeIdSchema.optional(),
  message: z.string().trim().min(1, 'Message cannot be empty').max(1500),
});
