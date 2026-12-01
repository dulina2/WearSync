import { ConsentType, DistanceUnit, ThemePreference } from '@prisma/client';

import { prisma } from '../config/database';

const MANAGED_CONSENT_TYPES: ConsentType[] = [
  ConsentType.TERMS,
  ConsentType.PRIVACY,
  ConsentType.HEALTH_DATA,
  ConsentType.AI_PROCESSING,
  ConsentType.BLUETOOTH,
];

export const userPreferencesService = {
  async getSettings(userId: string) {
    const existing = await prisma.userSetting.findUnique({
      where: { userId },
    });

    const record =
      existing ??
      (await prisma.userSetting.create({
        data: { userId },
      }));

    return {
      themeMode: record.themeMode,
      locale: record.locale,
      distanceUnit: record.distanceUnit,
      autoSyncEnabled: record.autoSyncEnabled,
      updatedAt: record.updatedAt.toISOString(),
    };
  },

  async updateSettings(
    userId: string,
    input: {
      themeMode?: ThemePreference;
      locale?: string;
      distanceUnit?: DistanceUnit;
      autoSyncEnabled?: boolean;
    },
  ) {
    const updated = await prisma.userSetting.upsert({
      where: { userId },
      create: {
        userId,
        themeMode: input.themeMode ?? ThemePreference.SYSTEM,
        locale: input.locale ?? 'en',
        distanceUnit: input.distanceUnit ?? DistanceUnit.KM,
        autoSyncEnabled: input.autoSyncEnabled ?? true,
      },
      update: {
        ...(input.themeMode !== undefined ? { themeMode: input.themeMode } : {}),
        ...(input.locale !== undefined ? { locale: input.locale } : {}),
        ...(input.distanceUnit !== undefined
          ? { distanceUnit: input.distanceUnit }
          : {}),
        ...(input.autoSyncEnabled !== undefined
          ? { autoSyncEnabled: input.autoSyncEnabled }
          : {}),
      },
    });

    return {
      themeMode: updated.themeMode,
      locale: updated.locale,
      distanceUnit: updated.distanceUnit,
      autoSyncEnabled: updated.autoSyncEnabled,
      updatedAt: updated.updatedAt.toISOString(),
    };
  },

  async listConsents(userId: string) {
    const rows = await prisma.privacyConsent.findMany({
      where: { userId },
      orderBy: { grantedAt: 'desc' },
    });

    return MANAGED_CONSENT_TYPES.map((type) => {
      const latest = rows.find((r) => r.consentType === type);
      const granted = latest
        ? latest.granted && latest.revokedAt === null
        : type === ConsentType.TERMS || type === ConsentType.PRIVACY;

      return {
        consentType: type,
        granted,
        policyVersion: latest?.policyVersion ?? '2026.1',
        updatedAt: (latest?.revokedAt ?? latest?.grantedAt ?? new Date()).toISOString(),
      };
    });
  },

  async updateConsent(
    userId: string,
    input: { consentType: ConsentType; granted: boolean; policyVersion: string },
  ) {
    const now = new Date();
    const created = await prisma.privacyConsent.create({
      data: {
        userId,
        consentType: input.consentType,
        granted: input.granted,
        policyVersion: input.policyVersion,
        grantedAt: now,
        revokedAt: input.granted ? null : now,
      },
    });

    return {
      consentType: created.consentType,
      granted: created.granted && created.revokedAt === null,
      policyVersion: created.policyVersion,
      updatedAt: (created.revokedAt ?? created.grantedAt).toISOString(),
    };
  },
};
