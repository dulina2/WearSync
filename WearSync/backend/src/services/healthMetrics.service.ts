import { DataSource, HeartRateContext } from '@prisma/client';

import { prisma } from '../config/database';

export const HEALTH_INFORMATIONAL_DISCLAIMER =
  'Informational only. WearSync does not diagnose medical conditions or recommend medication.';

export interface MetricsQueryOptions {
  days: number;
  dataSource?: DataSource;
}

export interface CreateManualHeartRateInput {
  bpm: number;
  measurementContext: HeartRateContext;
  measuredAt: string;
}

export interface CreateManualSleepInput {
  sleepStartAt: string;
  sleepEndAt: string;
  deepMinutes?: number | null;
  lightMinutes?: number | null;
  remMinutes?: number | null;
  awakeMinutes?: number | null;
}

export const healthMetricsService = {
  async getHeartRateSummary(userId: string, query: MetricsQueryOptions) {
    const startAt = new Date(Date.now() - query.days * 24 * 60 * 60 * 1000);

    const records = await prisma.heartRateRecord.findMany({
      where: {
        userId,
        measuredAt: { gte: startAt },
        ...(query.dataSource ? { dataSource: query.dataSource } : {}),
      },
      orderBy: { measuredAt: 'desc' },
      take: 200,
    });

    if (records.length === 0) {
      return {
        days: query.days,
        latestBpm: null,
        minBpm: null,
        maxBpm: null,
        avgBpm: null,
        restingAvgBpm: null,
        primarySource: 'NONE',
        isDemo: false,
        disclaimer: HEALTH_INFORMATIONAL_DISCLAIMER,
        records: [],
      };
    }

    const bpms = records.map((r) => r.bpm);
    const minBpm = Math.min(...bpms);
    const maxBpm = Math.max(...bpms);
    const avgBpm = Math.round(bpms.reduce((a, b) => a + b, 0) / bpms.length);

    const resting = records.filter(
      (r) => r.measurementContext === HeartRateContext.RESTING,
    );
    const restingAvgBpm =
      resting.length > 0
        ? Math.round(
            resting.reduce((a, r) => a + r.bpm, 0) / resting.length,
          )
        : null;

    return {
      days: query.days,
      latestBpm: records[0].bpm,
      minBpm,
      maxBpm,
      avgBpm,
      restingAvgBpm,
      primarySource: records[0].dataSource,
      isDemo: records.every((r) => r.isDemo),
      disclaimer: HEALTH_INFORMATIONAL_DISCLAIMER,
      records: records.map((r) => ({
        id: r.id,
        bpm: r.bpm,
        measurementContext: r.measurementContext,
        dataSource: r.dataSource,
        isDemo: r.isDemo,
        measuredAt: r.measuredAt.toISOString(),
      })),
    };
  },

  async createManualHeartRate(userId: string, input: CreateManualHeartRateInput) {
    const created = await prisma.heartRateRecord.create({
      data: {
        userId,
        bpm: input.bpm,
        measurementContext: input.measurementContext,
        dataSource: DataSource.MANUAL,
        isDemo: false,
        measuredAt: new Date(input.measuredAt),
      },
    });

    return {
      id: created.id,
      bpm: created.bpm,
      measurementContext: created.measurementContext,
      dataSource: created.dataSource,
      isDemo: created.isDemo,
      measuredAt: created.measuredAt.toISOString(),
    };
  },

  async getSleepSummary(userId: string, query: MetricsQueryOptions) {
    const startAt = new Date(Date.now() - query.days * 24 * 60 * 60 * 1000);

    const nights = await prisma.sleepRecord.findMany({
      where: {
        userId,
        sleepStartAt: { gte: startAt },
        ...(query.dataSource ? { dataSource: query.dataSource } : {}),
      },
      orderBy: { sleepStartAt: 'desc' },
      take: 60,
    });

    if (nights.length === 0) {
      return {
        days: query.days,
        totalNights: 0,
        avgDurationMinutes: 0,
        primarySource: 'NONE',
        isDemo: false,
        disclaimer: HEALTH_INFORMATIONAL_DISCLAIMER,
        nights: [],
      };
    }

    const avgDurationMinutes = Math.round(
      nights.reduce((sum, n) => sum + n.durationMinutes, 0) / nights.length,
    );

    return {
      days: query.days,
      totalNights: nights.length,
      avgDurationMinutes,
      primarySource: nights[0].dataSource,
      isDemo: nights.every((n) => n.isDemo),
      disclaimer: HEALTH_INFORMATIONAL_DISCLAIMER,
      nights: nights.map((n) => ({
        id: n.id,
        sleepStartAt: n.sleepStartAt.toISOString(),
        sleepEndAt: n.sleepEndAt.toISOString(),
        durationMinutes: n.durationMinutes,
        deepMinutes: n.deepMinutes,
        lightMinutes: n.lightMinutes,
        remMinutes: n.remMinutes,
        awakeMinutes: n.awakeMinutes,
        dataSource: n.dataSource,
        isDemo: n.isDemo,
      })),
    };
  },

  async createManualSleep(userId: string, input: CreateManualSleepInput) {
    const startAt = new Date(input.sleepStartAt);
    const endAt = new Date(input.sleepEndAt);
    const durationMinutes = Math.max(
      1,
      Math.round((endAt.getTime() - startAt.getTime()) / 60000),
    );

    const created = await prisma.sleepRecord.create({
      data: {
        userId,
        sleepStartAt: startAt,
        sleepEndAt: endAt,
        durationMinutes,
        deepMinutes: input.deepMinutes ?? null,
        lightMinutes: input.lightMinutes ?? null,
        remMinutes: input.remMinutes ?? null,
        awakeMinutes: input.awakeMinutes ?? null,
        dataSource: DataSource.MANUAL,
        isDemo: false,
      },
    });

    return {
      id: created.id,
      sleepStartAt: created.sleepStartAt.toISOString(),
      sleepEndAt: created.sleepEndAt.toISOString(),
      durationMinutes: created.durationMinutes,
      deepMinutes: created.deepMinutes,
      lightMinutes: created.lightMinutes,
      remMinutes: created.remMinutes,
      awakeMinutes: created.awakeMinutes,
      dataSource: created.dataSource,
      isDemo: created.isDemo,
    };
  },
};
