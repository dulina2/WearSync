import { ConsentType, DistanceUnit, ThemePreference } from '@prisma/client';
import { z } from 'zod';

export const updateUserSettingsSchema = z
  .object({
    themeMode: z.nativeEnum(ThemePreference).optional(),
    locale: z.string().trim().min(2).max(16).optional(),
    distanceUnit: z.nativeEnum(DistanceUnit).optional(),
    autoSyncEnabled: z.boolean().optional(),
  })
  .refine((data) => Object.keys(data).length > 0, {
    message: 'At least one setting must be provided',
  });

export const updatePrivacyConsentSchema = z.object({
  consentType: z.nativeEnum(ConsentType),
  granted: z.boolean(),
  policyVersion: z.string().trim().min(1).max(32).default('2026.1'),
});
