import { prisma } from '../config/database';

export interface ActivitySummaryDto {
  period: 'daily' | 'weekly' | 'monthly';
  startDate: string;
  endDate: string;
  totalSteps: number;
  totalDistanceMeters: number;
  totalActiveMinutes: number;
  dailyStepGoal: number;
  primarySource: string;
  isDemo: boolean;
  series: Array<{
    date: string;
    label: string;
    steps: number;
    distanceMeters: number;
    activeMinutes: number;
  }>;
  recentRecords: Array<{
    id: string;
    steps: number;
    distanceMeters: number;
    activeMinutes: number;
    dataSource: string;
    isDemo: boolean;
    recordedStartAt: string;
    recordedEndAt: string;
  }>;
}

function toIsoDate(date: Date): string {
  return date.toISOString().split('T')[0];
}

function parseAnchorDate(dateParam?: string): Date {
  if (!dateParam) {
    const now = new Date();
    return new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));
  }
  return new Date(`${dateParam}T00:00:00.000Z`);
}

function weekdayShortLabel(date: Date): string {
  return ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][date.getUTCDay()] ?? '';
}

export const activitySummaryService = {
  async getSummary(
    userId: string,
    period: 'daily' | 'weekly' | 'monthly',
    dateParam?: string,
  ): Promise<ActivitySummaryDto> {
    const anchor = parseAnchorDate(dateParam);
    const start = new Date(anchor);

    if (period === 'weekly') {
      start.setUTCDate(anchor.getUTCDate() - 6);
    } else if (period === 'monthly') {
      start.setUTCDate(anchor.getUTCDate() - 29);
    }

    const endExclusive = new Date(anchor);
    endExclusive.setUTCDate(anchor.getUTCDate() + 1);

    const [summaries, recentRecords, activeGoal] = await Promise.all([
      prisma.dailyActivitySummary.findMany({
        where: {
          userId,
          summaryDate: {
            gte: start,
            lte: anchor,
          },
        },
        orderBy: { summaryDate: 'asc' },
      }),
      prisma.activityRecord.findMany({
        where: {
          userId,
          deletedAt: null,
          recordedStartAt: {
            gte: start,
            lt: endExclusive,
          },
        },
        orderBy: { recordedStartAt: 'desc' },
        take: 10,
      }),
      prisma.activityGoal.findFirst({
        where: {
          userId,
          goalType: 'STEPS',
          period: 'DAILY',
          isActive: true,
          deletedAt: null,
        },
        orderBy: { createdAt: 'desc' },
      }),
    ]);

    const totalSteps = summaries.reduce((acc, s) => acc + s.totalSteps, 0);
    const totalDistanceMeters = summaries.reduce(
      (acc, s) => acc + Number(s.totalDistanceMeters),
      0,
    );
    const totalActiveMinutes = summaries.reduce(
      (acc, s) => acc + s.totalActiveMinutes,
      0,
    );

    const primarySource =
      summaries.length > 0 ? summaries[summaries.length - 1].primarySource : 'NONE';
    const isDemo =
      primarySource === 'DEMO' || recentRecords.some((record) => record.isDemo);

    const series = summaries.map((item) => ({
      date: toIsoDate(item.summaryDate),
      label:
        period === 'monthly'
          ? String(item.summaryDate.getUTCDate())
          : weekdayShortLabel(item.summaryDate),
      steps: item.totalSteps,
      distanceMeters: Number(item.totalDistanceMeters),
      activeMinutes: item.totalActiveMinutes,
    }));

    return {
      period,
      startDate: toIsoDate(start),
      endDate: toIsoDate(anchor),
      totalSteps,
      totalDistanceMeters: Number(totalDistanceMeters.toFixed(2)),
      totalActiveMinutes,
      dailyStepGoal: activeGoal?.targetValue ?? 10000,
      primarySource,
      isDemo,
      series,
      recentRecords: recentRecords.map((rec) => ({
        id: rec.id,
        steps: rec.steps,
        distanceMeters: Number(rec.distanceMeters),
        activeMinutes: rec.activeMinutes,
        dataSource: rec.dataSource,
        isDemo: rec.isDemo,
        recordedStartAt: rec.recordedStartAt.toISOString(),
        recordedEndAt: rec.recordedEndAt.toISOString(),
      })),
    };
  },
};
