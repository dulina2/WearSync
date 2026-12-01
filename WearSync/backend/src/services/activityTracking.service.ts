import { DataSource } from '@prisma/client';

import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';

export interface ActivityHistoryQuery {
  page: number;
  limit: number;
  startDate?: string;
  endDate?: string;
  dataSource?: DataSource;
}

export interface CreateManualActivityInput {
  steps: number;
  distanceMeters: number;
  activeMinutes: number;
  caloriesKcal?: number | null;
  recordedStartAt: string;
  recordedEndAt: string;
}

export interface CreateManualWorkoutInput {
  workoutType: string;
  durationMinutes: number;
  distanceMeters?: number | null;
  caloriesKcal?: number | null;
  avgHeartRate?: number | null;
  startedAt: string;
  endedAt: string;
}

function toUtcDateOnly(date: Date): Date {
  const datePart = date.toISOString().split('T')[0];
  return new Date(`${datePart}T00:00:00.000Z`);
}

async function recomputeDailySummary(userId: string, dayStart: Date): Promise<void> {
  const nextDay = new Date(dayStart);
  nextDay.setUTCDate(dayStart.getUTCDate() + 1);

  const dayRecords = await prisma.activityRecord.findMany({
    where: {
      userId,
      deletedAt: null,
      isDemo: false,
      recordedStartAt: {
        gte: dayStart,
        lt: nextDay,
      },
    },
  });

  const totalSteps = dayRecords.reduce((sum, rec) => sum + rec.steps, 0);
  const totalDistanceMeters = dayRecords.reduce(
    (sum, rec) => sum + Number(rec.distanceMeters),
    0,
  );
  const totalActiveMinutes = dayRecords.reduce(
    (sum, rec) => sum + rec.activeMinutes,
    0,
  );
  const primarySource =
    dayRecords.length > 0 ? dayRecords[dayRecords.length - 1].dataSource : DataSource.MANUAL;

  await prisma.dailyActivitySummary.upsert({
    where: {
      userId_summaryDate: {
        userId,
        summaryDate: dayStart,
      },
    },
    update: {
      totalSteps,
      totalDistanceMeters,
      totalActiveMinutes,
      primarySource,
      lastAggregatedAt: new Date(),
    },
    create: {
      userId,
      summaryDate: dayStart,
      totalSteps,
      totalDistanceMeters,
      totalActiveMinutes,
      primarySource,
      lastAggregatedAt: new Date(),
    },
  });
}

export const activityTrackingService = {
  async listHistory(userId: string, query: ActivityHistoryQuery) {
    const startAt = query.startDate
      ? new Date(`${query.startDate}T00:00:00.000Z`)
      : undefined;
    const endExclusive = query.endDate
      ? new Date(new Date(`${query.endDate}T00:00:00.000Z`).getTime() + 86400000)
      : undefined;

    const where = {
      userId,
      deletedAt: null,
      ...(query.dataSource ? { dataSource: query.dataSource } : {}),
      ...(startAt || endExclusive
        ? {
            recordedStartAt: {
              ...(startAt ? { gte: startAt } : {}),
              ...(endExclusive ? { lt: endExclusive } : {}),
            },
          }
        : {}),
    };

    const skip = (query.page - 1) * query.limit;

    const [records, total, workouts] = await Promise.all([
      prisma.activityRecord.findMany({
        where,
        orderBy: { recordedStartAt: 'desc' },
        skip,
        take: query.limit,
      }),
      prisma.activityRecord.count({ where }),
      prisma.workoutRecord.findMany({
        where: {
          userId,
          ...(query.dataSource ? { dataSource: query.dataSource } : {}),
        },
        orderBy: { startedAt: 'desc' },
        take: query.page === 1 ? 10 : 0,
      }),
    ]);

    return {
      records: records.map((rec) => ({
        id: rec.id,
        steps: rec.steps,
        distanceMeters: Number(rec.distanceMeters),
        activeMinutes: rec.activeMinutes,
        caloriesKcal: rec.caloriesKcal !== null ? Number(rec.caloriesKcal) : null,
        dataSource: rec.dataSource,
        isDemo: rec.isDemo,
        recordedStartAt: rec.recordedStartAt.toISOString(),
        recordedEndAt: rec.recordedEndAt.toISOString(),
      })),
      workouts: workouts.map((w) => ({
        id: w.id,
        workoutType: w.workoutType,
        durationMinutes: w.durationMinutes,
        distanceMeters: w.distanceMeters !== null ? Number(w.distanceMeters) : null,
        caloriesKcal: w.caloriesKcal !== null ? Number(w.caloriesKcal) : null,
        avgHeartRate: w.avgHeartRate,
        dataSource: w.dataSource,
        isDemo: w.isDemo,
        startedAt: w.startedAt.toISOString(),
        endedAt: w.endedAt.toISOString(),
      })),
      pagination: {
        page: query.page,
        limit: query.limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / query.limit)),
      },
    };
  },

  async getById(userId: string, id: string) {
    const rec = await prisma.activityRecord.findFirst({
      where: { id, userId, deletedAt: null },
    });
    if (!rec) {
      throw ApiError.notFound('Activity record not found');
    }

    return {
      id: rec.id,
      steps: rec.steps,
      distanceMeters: Number(rec.distanceMeters),
      activeMinutes: rec.activeMinutes,
      caloriesKcal: rec.caloriesKcal !== null ? Number(rec.caloriesKcal) : null,
      dataSource: rec.dataSource,
      isDemo: rec.isDemo,
      recordedStartAt: rec.recordedStartAt.toISOString(),
      recordedEndAt: rec.recordedEndAt.toISOString(),
    };
  },

  async createManualActivity(userId: string, input: CreateManualActivityInput) {
    const startAt = new Date(input.recordedStartAt);
    const endAt = new Date(input.recordedEndAt);

    const created = await prisma.activityRecord.create({
      data: {
        userId,
        dataSource: DataSource.MANUAL,
        isDemo: false,
        steps: input.steps,
        distanceMeters: input.distanceMeters,
        activeMinutes: input.activeMinutes,
        caloriesKcal: input.caloriesKcal ?? null,
        recordedStartAt: startAt,
        recordedEndAt: endAt,
      },
    });

    await recomputeDailySummary(userId, toUtcDateOnly(startAt));

    return {
      id: created.id,
      steps: created.steps,
      distanceMeters: Number(created.distanceMeters),
      activeMinutes: created.activeMinutes,
      caloriesKcal:
        created.caloriesKcal !== null ? Number(created.caloriesKcal) : null,
      dataSource: created.dataSource,
      isDemo: created.isDemo,
      recordedStartAt: created.recordedStartAt.toISOString(),
      recordedEndAt: created.recordedEndAt.toISOString(),
    };
  },

  async deleteActivityRecord(userId: string, id: string) {
    const existing = await prisma.activityRecord.findFirst({
      where: { id, userId, deletedAt: null },
    });
    if (!existing) {
      throw ApiError.notFound('Activity record not found');
    }

    await prisma.activityRecord.update({
      where: { id: existing.id },
      data: { deletedAt: new Date() },
    });

    await recomputeDailySummary(userId, toUtcDateOnly(existing.recordedStartAt));
  },

  async listWorkouts(userId: string, page: number, limit: number) {
    const skip = (page - 1) * limit;
    const [items, total] = await Promise.all([
      prisma.workoutRecord.findMany({
        where: { userId },
        orderBy: { startedAt: 'desc' },
        skip,
        take: limit,
      }),
      prisma.workoutRecord.count({ where: { userId } }),
    ]);

    return {
      workouts: items.map((w) => ({
        id: w.id,
        workoutType: w.workoutType,
        durationMinutes: w.durationMinutes,
        distanceMeters: w.distanceMeters !== null ? Number(w.distanceMeters) : null,
        caloriesKcal: w.caloriesKcal !== null ? Number(w.caloriesKcal) : null,
        avgHeartRate: w.avgHeartRate,
        dataSource: w.dataSource,
        isDemo: w.isDemo,
        startedAt: w.startedAt.toISOString(),
        endedAt: w.endedAt.toISOString(),
      })),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  },

  async createManualWorkout(userId: string, input: CreateManualWorkoutInput) {
    const created = await prisma.workoutRecord.create({
      data: {
        userId,
        workoutType: input.workoutType,
        durationMinutes: input.durationMinutes,
        distanceMeters: input.distanceMeters ?? null,
        caloriesKcal: input.caloriesKcal ?? null,
        avgHeartRate: input.avgHeartRate ?? null,
        dataSource: DataSource.MANUAL,
        isDemo: false,
        startedAt: new Date(input.startedAt),
        endedAt: new Date(input.endedAt),
      },
    });

    return {
      id: created.id,
      workoutType: created.workoutType,
      durationMinutes: created.durationMinutes,
      distanceMeters:
        created.distanceMeters !== null ? Number(created.distanceMeters) : null,
      caloriesKcal:
        created.caloriesKcal !== null ? Number(created.caloriesKcal) : null,
      avgHeartRate: created.avgHeartRate,
      dataSource: created.dataSource,
      isDemo: created.isDemo,
      startedAt: created.startedAt.toISOString(),
      endedAt: created.endedAt.toISOString(),
    };
  },
};
