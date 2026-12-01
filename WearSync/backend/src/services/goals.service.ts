import { GoalPeriod, GoalType, NotificationCategory } from '@prisma/client';

import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';

export interface CreateGoalInput {
  goalType: GoalType;
  targetValue: number;
  period: GoalPeriod;
  isActive?: boolean;
  startsAt?: string;
  endsAt?: string | null;
}

export interface UpdateGoalInput {
  goalType?: GoalType;
  targetValue?: number;
  period?: GoalPeriod;
  isActive?: boolean;
  startsAt?: string;
  endsAt?: string | null;
}

function startOfUtcDay(date: Date): Date {
  return new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()));
}

async function computeCurrentProgress(
  userId: string,
  goalType: GoalType,
  period: GoalPeriod,
): Promise<number> {
  const now = new Date();
  const today = startOfUtcDay(now);
  const startDate =
    period === GoalPeriod.DAILY
      ? today
      : new Date(today.getTime() - 6 * 24 * 60 * 60 * 1000);

  if (goalType === GoalType.SLEEP_MINUTES) {
    const sleepRows = await prisma.sleepRecord.findMany({
      where: {
        userId,
        sleepEndAt: { gte: startDate },
      },
      select: { durationMinutes: true },
    });
    return sleepRows.reduce((sum, r) => sum + r.durationMinutes, 0);
  }

  const summaries = await prisma.dailyActivitySummary.findMany({
    where: {
      userId,
      summaryDate: { gte: startDate },
    },
    select: {
      totalSteps: true,
      totalActiveMinutes: true,
      totalDistanceMeters: true,
    },
  });

  switch (goalType) {
    case GoalType.STEPS:
      return summaries.reduce((sum, s) => sum + s.totalSteps, 0);
    case GoalType.ACTIVE_MINUTES:
      return summaries.reduce((sum, s) => sum + s.totalActiveMinutes, 0);
    case GoalType.DISTANCE_METERS:
      return Math.round(
        summaries.reduce((sum, s) => sum + Number(s.totalDistanceMeters), 0),
      );
  }
}

function serializeGoal(
  goal: {
    id: string;
    goalType: GoalType;
    targetValue: number;
    period: GoalPeriod;
    isActive: boolean;
    startsAt: Date;
    endsAt: Date | null;
    createdAt: Date;
    updatedAt: Date;
  },
  currentValue: number,
) {
  const progressRatio =
    goal.targetValue > 0
      ? Math.min(1, Number((currentValue / goal.targetValue).toFixed(3)))
      : 0;
  return {
    id: goal.id,
    goalType: goal.goalType,
    targetValue: goal.targetValue,
    period: goal.period,
    isActive: goal.isActive,
    currentValue,
    progressRatio,
    startsAt: goal.startsAt.toISOString(),
    endsAt: goal.endsAt ? goal.endsAt.toISOString() : null,
    createdAt: goal.createdAt.toISOString(),
    updatedAt: goal.updatedAt.toISOString(),
  };
}

export const goalsService = {
  async listGoals(userId: string) {
    const goals = await prisma.activityGoal.findMany({
      where: { userId, deletedAt: null },
      orderBy: [{ isActive: 'desc' }, { createdAt: 'desc' }],
    });

    const enriched = await Promise.all(
      goals.map(async (goal) => {
        const current = await computeCurrentProgress(
          userId,
          goal.goalType,
          goal.period,
        );
        return serializeGoal(goal, current);
      }),
    );

    return enriched;
  },

  async createGoal(userId: string, input: CreateGoalInput) {
    const startsAt = input.startsAt
      ? startOfUtcDay(new Date(input.startsAt))
      : startOfUtcDay(new Date());
    const endsAt = input.endsAt ? startOfUtcDay(new Date(input.endsAt)) : null;

    const goal = await prisma.activityGoal.create({
      data: {
        userId,
        goalType: input.goalType,
        targetValue: input.targetValue,
        period: input.period,
        isActive: input.isActive ?? true,
        startsAt,
        endsAt,
      },
    });

    const settings = await prisma.notificationSetting.findUnique({
      where: { userId },
      select: { goalAlertsEnabled: true },
    });

    if (settings?.goalAlertsEnabled ?? true) {
      await prisma.notification.create({
        data: {
          userId,
          category: NotificationCategory.GOAL_PROGRESS,
          title: 'Goal Created',
          body: `Tracking ${input.period.toLowerCase()} target of ${input.targetValue} for ${input.goalType.replace('_', ' ').toLowerCase()}.`,
          sentAt: new Date(),
        },
      });
    }

    const current = await computeCurrentProgress(userId, goal.goalType, goal.period);
    return serializeGoal(goal, current);
  },

  async updateGoal(userId: string, goalId: string, input: UpdateGoalInput) {
    const existing = await prisma.activityGoal.findFirst({
      where: { id: goalId, userId, deletedAt: null },
    });

    if (!existing) {
      throw ApiError.notFound('Activity goal not found');
    }

    const updated = await prisma.activityGoal.update({
      where: { id: existing.id },
      data: {
        ...(input.goalType !== undefined ? { goalType: input.goalType } : {}),
        ...(input.targetValue !== undefined ? { targetValue: input.targetValue } : {}),
        ...(input.period !== undefined ? { period: input.period } : {}),
        ...(input.isActive !== undefined ? { isActive: input.isActive } : {}),
        ...(input.startsAt !== undefined
          ? { startsAt: startOfUtcDay(new Date(input.startsAt)) }
          : {}),
        ...(input.endsAt !== undefined
          ? { endsAt: input.endsAt ? startOfUtcDay(new Date(input.endsAt)) : null }
          : {}),
      },
    });

    const current = await computeCurrentProgress(
      userId,
      updated.goalType,
      updated.period,
    );
    return serializeGoal(updated, current);
  },

  async deleteGoal(userId: string, goalId: string) {
    const existing = await prisma.activityGoal.findFirst({
      where: { id: goalId, userId, deletedAt: null },
    });

    if (!existing) {
      throw ApiError.notFound('Activity goal not found');
    }

    await prisma.activityGoal.update({
      where: { id: existing.id },
      data: {
        isActive: false,
        deletedAt: new Date(),
      },
    });
  },
};
