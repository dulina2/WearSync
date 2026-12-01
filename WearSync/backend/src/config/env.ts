import dotenv from 'dotenv';
import { z } from 'zod';

dotenv.config();

export const envSchema = z
  .object({
    NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
    PORT: z.coerce.number().int().min(1).max(65535).default(4000),
    DATABASE_URL: z.string().optional(),
    JWT_ACCESS_SECRET: z
      .string()
      .min(16)
      .default('dev_only_wearsync_access_secret_key_change_in_prod'),
    JWT_REFRESH_SECRET: z
      .string()
      .min(16)
      .default('dev_only_wearsync_refresh_secret_key_change_in_prod'),
    JWT_ACCESS_EXPIRES_IN: z.string().default('15m'),
    JWT_REFRESH_EXPIRES_IN: z.string().default('7d'),
    CORS_ORIGIN: z.string().default('http://localhost:3000'),
    RATE_LIMIT_WINDOW_MS: z.coerce.number().int().positive().default(15 * 60 * 1000),
    RATE_LIMIT_MAX: z.coerce.number().int().positive().default(100),
    GEMINI_API_KEY: z.string().optional(),
  })
  .superRefine((data, ctx) => {
    if (data.NODE_ENV === 'production') {
      if (!data.DATABASE_URL) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['DATABASE_URL'],
          message: 'DATABASE_URL is required in production',
        });
      }
      if (data.JWT_ACCESS_SECRET.startsWith('dev_only_')) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['JWT_ACCESS_SECRET'],
          message: 'Must provide a strong JWT_ACCESS_SECRET in production',
        });
      }
      if (data.JWT_REFRESH_SECRET.startsWith('dev_only_')) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          path: ['JWT_REFRESH_SECRET'],
          message: 'Must provide a strong JWT_REFRESH_SECRET in production',
        });
      }
    }
  });

export type AppEnvConfig = z.infer<typeof envSchema>;

export function parseEnv(source: Record<string, string | undefined>): AppEnvConfig {
  const result = envSchema.safeParse(source);
  if (!result.success) {
    const formatted = result.error.issues
      .map((issue) => `${issue.path.join('.')}: ${issue.message}`)
      .join('; ');
    throw new Error(`Invalid backend environment configuration: ${formatted}`);
  }
  return result.data;
}

export const env: AppEnvConfig = parseEnv(process.env);
