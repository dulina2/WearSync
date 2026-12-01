import { z } from 'zod';

const strongPasswordSchema = z
  .string()
  .min(8, 'Password must be at least 8 characters')
  .max(128, 'Password is too long')
  .regex(/[A-Z]/, 'Password must include an uppercase letter')
  .regex(/[a-z]/, 'Password must include a lowercase letter')
  .regex(/[0-9]/, 'Password must include a number');

export const registerBodySchema = z.object({
  fullName: z.string().trim().min(2).max(120),
  email: z.string().trim().email().max(255).transform((val) => val.toLowerCase()),
  password: strongPasswordSchema,
  privacyConsentAccepted: z.literal(true, {
    errorMap: () => ({ message: 'Privacy consent must be accepted to register' }),
  }),
  dateOfBirth: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/, 'dateOfBirth must be YYYY-MM-DD')
    .optional(),
  timezone: z.string().trim().min(1).max(64).optional(),
});

export const loginBodySchema = z.object({
  email: z.string().trim().email().transform((val) => val.toLowerCase()),
  password: z.string().min(1, 'Password is required'),
});

export const refreshBodySchema = z.object({
  refreshToken: z.string().min(10, 'refreshToken is required'),
});

export const logoutBodySchema = z.object({
  refreshToken: z.string().min(10).optional(),
});

export const forgotPasswordBodySchema = z.object({
  email: z.string().trim().email().transform((val) => val.toLowerCase()),
});

export const resetPasswordBodySchema = z.object({
  token: z.string().min(10, 'Reset token is required'),
  newPassword: strongPasswordSchema,
});

export const updateProfileBodySchema = z.object({
  fullName: z.string().trim().min(2).max(120).optional(),
  timezone: z.string().trim().min(1).max(64).optional(),
  avatarUrl: z
    .string()
    .url()
    .max(512)
    .refine(
      (val) => {
        try {
          const parsed = new URL(val);
          return parsed.protocol === 'https:' || parsed.protocol === 'http:';
        } catch {
          return false;
        }
      },
      { message: 'avatarUrl must use http or https protocol' },
    )
    .nullable()
    .optional(),
  dateOfBirth: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/)
    .nullable()
    .optional(),
  heightCm: z.coerce.number().min(50).max(260).nullable().optional(),
  weightKg: z.coerce.number().min(20).max(350).nullable().optional(),
});
