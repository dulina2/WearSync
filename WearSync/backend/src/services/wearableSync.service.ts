import { DataSource, DeviceStatus, HeartRateContext, SyncStatus } from '@prisma/client';

import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';

export interface ActivitySampleInput {
  externalRecordId: string;
  steps: number;
  distanceMeters: number;
  activeMinutes: number;
  caloriesKcal?: number | null;
  recordedStartAt: string;
  recordedEndAt: string;
}

export interface HeartRateSampleInput {
  externalRecordId: string;
  bpm: number;
  measurementContext?: HeartRateContext;
  measuredAt: string;
}

export interface SleepSampleInput {
  externalRecordId: string;
  sleepStartAt: string;
  sleepEndAt: string;
  durationMinutes: number;
  deepMinutes?: number | null;
  lightMinutes?: number | null;
  remMinutes?: number | null;
  awakeMinutes?: number | null;
}

export interface WorkoutSampleInput {
  externalRecordId: string;
  workoutType: string;
  durationMinutes: number;
  distanceMeters?: number | null;
  caloriesKcal?: number | null;
  avgHeartRate?: number | null;
  startedAt: string;
  endedAt: string;
}

export interface SyncBatchInput {
  deviceId?: string;
  dataSource: DataSource;
  activityRecords: ActivitySampleInput[];
  heartRateRecords: HeartRateSampleInput[];
  sleepRecords: SleepSampleInput[];
  workoutRecords: WorkoutSampleInput[];
}

function dedupeByExternalId<T extends { externalRecordId: string }>(
  items: T[],
): { unique: T[]; inBatchDuplicates: number } {
  const seen = new Set<string>();
  const unique: T[] = [];
  let inBatchDuplicates = 0;

  for (const item of items) {
    if (seen.has(item.externalRecordId)) {
      inBatchDuplicates += 1;
      continue;
    }
    seen.add(item.externalRecordId);
    unique.push(item);
  }

  return { unique, inBatchDuplicates };
}

function toUtcDateOnly(isoDateTime: string): Date {
  const datePart = new Date(isoDateTime).toISOString().split('T')[0];
  return new Date(`${datePart}T00:00:00.000Z`);
}

export const wearableSyncService = {
  async ingestBatch(userId: string, input: SyncBatchInput) {
    if (input.deviceId) {
      const device = await prisma.device.findFirst({
        where: { id: input.deviceId, userId, deletedAt: null },
      });

      if (!device) {
        throw ApiError.notFound('Target wearable device not found');
      }

      if (device.status === DeviceStatus.UNSUPPORTED) {
        throw ApiError.badRequest(
          'Sync rejected: target wearable is marked as UNSUPPORTED protocol.',
        );
      }
    }

    const activityDeduped = dedupeByExternalId(input.activityRecords);
    const hrDeduped = dedupeByExternalId(input.heartRateRecords);
    const sleepDeduped = dedupeByExternalId(input.sleepRecords);
    const workoutDeduped = dedupeByExternalId(input.workoutRecords);

    let skippedDuplicates =
      activityDeduped.inBatchDuplicates +
      hrDeduped.inBatchDuplicates +
      sleepDeduped.inBatchDuplicates +
      workoutDeduped.inBatchDuplicates;

    // 1. Deduplicate against persisted ActivityRecords
    const existingActivityIds = new Set<string>();
    if (activityDeduped.unique.length > 0) {
      const existing = await prisma.activityRecord.findMany({
        where: {
          userId,
          dataSource: input.dataSource,
          externalRecordId: {
            in: activityDeduped.unique.map((r) => r.externalRecordId),
          },
        },
        select: { externalRecordId: true },
      });
      for (const row of existing) {
        if (row.externalRecordId) existingActivityIds.add(row.externalRecordId);
      }
    }

    const newActivityRecords = activityDeduped.unique.filter((r) => {
      if (existingActivityIds.has(r.externalRecordId)) {
        skippedDuplicates += 1;
        return false;
      }
      return true;
    });

    // 2. Deduplicate against persisted HeartRateRecords
    const existingHrIds = new Set<string>();
    if (hrDeduped.unique.length > 0) {
      const existing = await prisma.heartRateRecord.findMany({
        where: {
          userId,
          dataSource: input.dataSource,
          externalRecordId: {
            in: hrDeduped.unique.map((r) => r.externalRecordId),
          },
        },
        select: { externalRecordId: true },
      });
      for (const row of existing) {
        if (row.externalRecordId) existingHrIds.add(row.externalRecordId);
      }
    }

    const newHrRecords = hrDeduped.unique.filter((r) => {
      if (existingHrIds.has(r.externalRecordId)) {
        skippedDuplicates += 1;
        return false;
      }
      return true;
    });

    // 3. Deduplicate against persisted SleepRecords
    const existingSleepIds = new Set<string>();
    if (sleepDeduped.unique.length > 0) {
      const existing = await prisma.sleepRecord.findMany({
        where: {
          userId,
          dataSource: input.dataSource,
          externalRecordId: {
            in: sleepDeduped.unique.map((r) => r.externalRecordId),
          },
        },
        select: { externalRecordId: true },
      });
      for (const row of existing) {
        if (row.externalRecordId) existingSleepIds.add(row.externalRecordId);
      }
    }

    const newSleepRecords = sleepDeduped.unique.filter((r) => {
      if (existingSleepIds.has(r.externalRecordId)) {
        skippedDuplicates += 1;
        return false;
      }
      return true;
    });

    // 4. Deduplicate against persisted WorkoutRecords
    const existingWorkoutIds = new Set<string>();
    if (workoutDeduped.unique.length > 0) {
      const existing = await prisma.workoutRecord.findMany({
        where: {
          userId,
          dataSource: input.dataSource,
          externalRecordId: {
            in: workoutDeduped.unique.map((r) => r.externalRecordId),
          },
        },
        select: { externalRecordId: true },
      });
      for (const row of existing) {
        if (row.externalRecordId) existingWorkoutIds.add(row.externalRecordId);
      }
    }

    const newWorkoutRecords = workoutDeduped.unique.filter((r) => {
      if (existingWorkoutIds.has(r.externalRecordId)) {
        skippedDuplicates += 1;
        return false;
      }
      return true;
    });

    // Insert deduplicated batches
    if (newActivityRecords.length > 0) {
      await prisma.activityRecord.createMany({
        data: newActivityRecords.map((r) => ({
          userId,
          deviceId: input.deviceId ?? null,
          externalRecordId: r.externalRecordId,
          dataSource: input.dataSource,
          steps: r.steps,
          distanceMeters: r.distanceMeters,
          activeMinutes: r.activeMinutes,
          caloriesKcal: r.caloriesKcal ?? null,
          recordedStartAt: new Date(r.recordedStartAt),
          recordedEndAt: new Date(r.recordedEndAt),
          isDemo: false,
        })),
        skipDuplicates: true,
      });

      // Recompute affected daily summaries from non-deleted ActivityRecords
      const affectedDates = new Map<string, Date>();
      for (const r of newActivityRecords) {
        const day = toUtcDateOnly(r.recordedStartAt);
        affectedDates.set(day.toISOString(), day);
      }

      for (const summaryDate of affectedDates.values()) {
        const nextDay = new Date(summaryDate);
        nextDay.setUTCDate(summaryDate.getUTCDate() + 1);

        const dayRecords = await prisma.activityRecord.findMany({
          where: {
            userId,
            deletedAt: null,
            isDemo: false,
            recordedStartAt: {
              gte: summaryDate,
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

        await prisma.dailyActivitySummary.upsert({
          where: {
            userId_summaryDate: {
              userId,
              summaryDate,
            },
          },
          update: {
            totalSteps,
            totalDistanceMeters,
            totalActiveMinutes,
            primarySource: input.dataSource,
            lastAggregatedAt: new Date(),
          },
          create: {
            userId,
            summaryDate,
            totalSteps,
            totalDistanceMeters,
            totalActiveMinutes,
            primarySource: input.dataSource,
            lastAggregatedAt: new Date(),
          },
        });
      }
    }

    if (newHrRecords.length > 0) {
      await prisma.heartRateRecord.createMany({
        data: newHrRecords.map((r) => ({
          userId,
          deviceId: input.deviceId ?? null,
          externalRecordId: r.externalRecordId,
          bpm: r.bpm,
          measurementContext: r.measurementContext ?? HeartRateContext.UNSPECIFIED,
          dataSource: input.dataSource,
          isDemo: false,
          measuredAt: new Date(r.measuredAt),
        })),
        skipDuplicates: true,
      });
    }

    if (newSleepRecords.length > 0) {
      await prisma.sleepRecord.createMany({
        data: newSleepRecords.map((r) => ({
          userId,
          deviceId: input.deviceId ?? null,
          externalRecordId: r.externalRecordId,
          sleepStartAt: new Date(r.sleepStartAt),
          sleepEndAt: new Date(r.sleepEndAt),
          durationMinutes: r.durationMinutes,
          deepMinutes: r.deepMinutes ?? null,
          lightMinutes: r.lightMinutes ?? null,
          remMinutes: r.remMinutes ?? null,
          awakeMinutes: r.awakeMinutes ?? null,
          dataSource: input.dataSource,
          isDemo: false,
        })),
        skipDuplicates: true,
      });
    }

    if (newWorkoutRecords.length > 0) {
      await prisma.workoutRecord.createMany({
        data: newWorkoutRecords.map((r) => ({
          userId,
          deviceId: input.deviceId ?? null,
          externalRecordId: r.externalRecordId,
          workoutType: r.workoutType,
          durationMinutes: r.durationMinutes,
          distanceMeters: r.distanceMeters ?? null,
          caloriesKcal: r.caloriesKcal ?? null,
          avgHeartRate: r.avgHeartRate ?? null,
          dataSource: input.dataSource,
          isDemo: false,
          startedAt: new Date(r.startedAt),
          endedAt: new Date(r.endedAt),
        })),
        skipDuplicates: true,
      });
    }

    const totalInserted =
      newActivityRecords.length +
      newHrRecords.length +
      newSleepRecords.length +
      newWorkoutRecords.length;

    let syncLog = null;
    if (input.deviceId) {
      const now = new Date();
      syncLog = await prisma.deviceSyncLog.create({
        data: {
          deviceId: input.deviceId,
          userId,
          dataSource: input.dataSource,
          status: SyncStatus.SUCCESS,
          recordsSynced: totalInserted,
          startedAt: now,
          completedAt: now,
        },
      });

      await prisma.device.update({
        where: { id: input.deviceId },
        data: {
          status: DeviceStatus.CONNECTED,
          lastSyncedAt: now,
        },
      });
    }

    return {
      dataSource: input.dataSource,
      inserted: {
        activity: newActivityRecords.length,
        heartRate: newHrRecords.length,
        sleep: newSleepRecords.length,
        workouts: newWorkoutRecords.length,
      },
      totalInserted,
      skippedDuplicates,
      syncLog,
    };
  },

  async listSyncLogs(
    userId: string,
    options: { deviceId?: string; limit: number },
  ) {
    return prisma.deviceSyncLog.findMany({
      where: {
        userId,
        ...(options.deviceId ? { deviceId: options.deviceId } : {}),
      },
      include: {
        device: {
          select: {
            id: true,
            name: true,
            protocol: true,
          },
        },
      },
      orderBy: { startedAt: 'desc' },
      take: options.limit,
    });
  },
};
