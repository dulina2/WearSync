import {
  ConsentType,
  DataSource,
  DeviceProtocol,
  DeviceStatus,
  GoalPeriod,
  GoalType,
  InsightPeriodType,
  PrismaClient,
} from '@prisma/client';
import bcrypt from 'bcrypt';

const prisma = new PrismaClient();

async function main(): Promise<void> {
  const demoEmail = 'demo@wearsync.app';
  const passwordHash = await bcrypt.hash('DemoWearSync1!', 12);

  const user = await prisma.user.upsert({
    where: { email: demoEmail },
    update: {},
    create: {
      email: demoEmail,
      passwordHash,
      isEmailVerified: true,
      profile: {
        create: {
          fullName: 'Alex Morgan (Demo Profile)',
          timezone: 'America/Los_Angeles',
        },
      },
      userSetting: {
        create: {},
      },
      notificationSetting: {
        create: {},
      },
      privacyConsents: {
        createMany: {
          data: [
            { consentType: ConsentType.TERMS, granted: true, policyVersion: '1.0' },
            { consentType: ConsentType.PRIVACY, granted: true, policyVersion: '1.0' },
            { consentType: ConsentType.HEALTH_DATA, granted: true, policyVersion: '1.0' },
          ],
        },
      },
    },
  });

  const demoDevice = await prisma.device.upsert({
    where: {
      userId_hardwareIdentifier: {
        userId: user.id,
        hardwareIdentifier: 'DEMO-WATCH-001',
      },
    },
    update: {},
    create: {
      userId: user.id,
      name: 'WearSync Demo Watch',
      manufacturer: 'WearSync Preview',
      model: 'Sample Companion Model',
      hardwareIdentifier: 'DEMO-WATCH-001',
      protocol: DeviceProtocol.DEMO,
      status: DeviceStatus.DISCONNECTED,
      batteryLevel: 84,
      firmwareVersion: 'demo-1.0',
    },
  });

  const existingGoal = await prisma.activityGoal.findFirst({
    where: { userId: user.id, goalType: GoalType.STEPS, deletedAt: null },
  });
  if (!existingGoal) {
    await prisma.activityGoal.create({
      data: {
        userId: user.id,
        goalType: GoalType.STEPS,
        targetValue: 10000,
        period: GoalPeriod.DAILY,
        startsAt: new Date(),
      },
    });
  }

  // Seed 7 days of clearly tagged DEMO activity summaries & records
  const sampleSteps = [6850, 8420, 9610, 7290, 8840, 10450, 7420];
  for (let i = 0; i < sampleSteps.length; i += 1) {
    const day = new Date();
    day.setUTCHours(0, 0, 0, 0);
    day.setUTCDate(day.getUTCDate() - (sampleSteps.length - 1 - i));

    const steps = sampleSteps[i];
    const distanceMeters = Number((steps * 0.75).toFixed(2));
    const activeMinutes = Math.round(steps / 140);

    await prisma.dailyActivitySummary.upsert({
      where: {
        userId_summaryDate: {
          userId: user.id,
          summaryDate: day,
        },
      },
      update: {},
      create: {
        userId: user.id,
        summaryDate: day,
        totalSteps: steps,
        totalDistanceMeters: distanceMeters,
        totalActiveMinutes: activeMinutes,
        primarySource: DataSource.DEMO,
      },
    });

    await prisma.activityRecord.upsert({
      where: {
        userId_dataSource_externalRecordId: {
          userId: user.id,
          dataSource: DataSource.DEMO,
          externalRecordId: `demo-day-${i}`,
        },
      },
      update: {},
      create: {
        userId: user.id,
        deviceId: demoDevice.id,
        externalRecordId: `demo-day-${i}`,
        dataSource: DataSource.DEMO,
        steps,
        distanceMeters,
        activeMinutes,
        recordedStartAt: day,
        recordedEndAt: new Date(day.getTime() + 60 * 60 * 1000),
        isDemo: true,
      },
    });
  }

  const existingInsight = await prisma.aiInsightRecord.findFirst({
    where: { userId: user.id },
  });
  if (!existingInsight) {
    const today = new Date();
    const weekAgo = new Date(today.getTime() - 6 * 24 * 60 * 60 * 1000);
    await prisma.aiInsightRecord.create({
      data: {
        userId: user.id,
        periodType: InsightPeriodType.WEEKLY,
        periodStart: weekAgo,
        periodEnd: today,
        summaryText:
          'Demo Preview: Sample weekly steps averaged 8,411 steps/day across 7 demonstration days.',
        highlightsJson: { isDemo: true, averageSteps: 8411 },
        disclaimerText:
          'Informational summary generated on sample demonstration data. Not medical advice or diagnosis.',
        modelName: 'demo-seed',
      },
    });
  }

  console.log(`Seeded WearSync demo account: ${demoEmail}`);
}

main()
  .catch((error) => {
    console.error('Seed failed:', error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
