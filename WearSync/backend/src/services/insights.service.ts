import { Type } from '@google/genai';
import {
  AiMessageRole,
  ConsentType,
  InsightPeriodType,
} from '@prisma/client';

import { prisma } from '../config/database';
import { getGeminiClient, WEARSYNC_GEMINI_MODEL } from '../config/gemini';
import { ApiError } from '../utils/apiError';
import { HEALTH_INFORMATIONAL_DISCLAIMER } from './healthMetrics.service';

const SYSTEM_INSTRUCTION = `You are WearSync Insights, a supportive non-medical wearable companion assistant.
Rules:
1. Analyze ONLY the authenticated user's provided non-demo activity, sleep, heart-rate, and goal metrics.
2. Never diagnose medical conditions, interpret clinical risk, or recommend medication or medical treatment.
3. Never invent or guess numbers not present in the provided metrics context. If data is absent, state clearly that no records exist yet.
4. Keep responses clear, encouraging, and under 180 words.`;

function startOfUtcDay(date: Date): Date {
  return new Date(
    Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()),
  );
}

async function assertAiConsentGranted(userId: string): Promise<boolean> {
  const latestConsent = await prisma.privacyConsent.findFirst({
    where: {
      userId,
      consentType: ConsentType.AI_PROCESSING,
    },
    orderBy: { grantedAt: 'desc' },
  });

  if (latestConsent && (!latestConsent.granted || latestConsent.revokedAt !== null)) {
    throw ApiError.forbidden(
      'AI processing consent is currently revoked. Enable AI Insights in Privacy Settings to continue.',
    );
  }
  return true;
}

async function hasAiConsentGranted(userId: string): Promise<boolean> {
  const latestConsent = await prisma.privacyConsent.findFirst({
    where: {
      userId,
      consentType: ConsentType.AI_PROCESSING,
    },
    orderBy: { grantedAt: 'desc' },
  });
  if (!latestConsent) return true;
  return latestConsent.granted && latestConsent.revokedAt === null;
}

async function buildUserMetricsContext(userId: string) {
  const today = startOfUtcDay(new Date());
  const sevenDaysAgo = new Date(today.getTime() - 6 * 24 * 60 * 60 * 1000);

  const [dailySummaries, sleepRecords, heartRates, activeGoals] = await Promise.all([
    prisma.dailyActivitySummary.findMany({
      where: { userId, summaryDate: { gte: sevenDaysAgo } },
      orderBy: { summaryDate: 'asc' },
    }),
    prisma.sleepRecord.findMany({
      where: { userId, isDemo: false, sleepStartAt: { gte: sevenDaysAgo } },
      orderBy: { sleepStartAt: 'desc' },
      take: 14,
    }),
    prisma.heartRateRecord.findMany({
      where: { userId, isDemo: false, measuredAt: { gte: sevenDaysAgo } },
      orderBy: { measuredAt: 'desc' },
      take: 50,
    }),
    prisma.activityGoal.findMany({
      where: { userId, isActive: true, deletedAt: null },
    }),
  ]);

  const totalSteps = dailySummaries.reduce((sum, d) => sum + d.totalSteps, 0);
  const totalActiveMinutes = dailySummaries.reduce(
    (sum, d) => sum + d.totalActiveMinutes,
    0,
  );
  const totalDistanceMeters = Math.round(
    dailySummaries.reduce((sum, d) => sum + Number(d.totalDistanceMeters), 0),
  );
  const avgSleepMinutes =
    sleepRecords.length > 0
      ? Math.round(
          sleepRecords.reduce((sum, s) => sum + s.durationMinutes, 0) /
            sleepRecords.length,
        )
      : null;
  const avgHeartRateBpm =
    heartRates.length > 0
      ? Math.round(
          heartRates.reduce((sum, r) => sum + r.bpm, 0) / heartRates.length,
        )
      : null;

  return {
    periodStart: sevenDaysAgo,
    periodEnd: today,
    snapshot: {
      daysWithActivity: dailySummaries.length,
      totalSteps,
      totalActiveMinutes,
      totalDistanceMeters,
      sleepNightsRecorded: sleepRecords.length,
      avgSleepMinutes,
      heartRateReadingsRecorded: heartRates.length,
      avgHeartRateBpm,
      activeGoals: activeGoals.map((g) => ({
        goalType: g.goalType,
        period: g.period,
        targetValue: g.targetValue,
      })),
    },
  };
}

function mapGeminiError(error: unknown): ApiError {
  if (error instanceof ApiError) return error;
  const message =
    error instanceof Error ? error.message : 'Unexpected Gemini upstream failure';
  return ApiError.serviceUnavailable(
    `AI Insights could not reach Gemini right now: ${message}`,
    'AI_UPSTREAM_ERROR',
  );
}

export const insightsService = {
  async getDashboardInsights(userId: string) {
    const [insights, conversations, consentGranted, metrics] = await Promise.all([
      prisma.aiInsightRecord.findMany({
        where: { userId },
        orderBy: { generatedAt: 'desc' },
        take: 10,
      }),
      prisma.aiConversation.findMany({
        where: { userId, deletedAt: null },
        orderBy: { updatedAt: 'desc' },
        take: 15,
      }),
      hasAiConsentGranted(userId),
      buildUserMetricsContext(userId),
    ]);

    return {
      aiConsentGranted: consentGranted,
      disclaimer: HEALTH_INFORMATIONAL_DISCLAIMER,
      recentMetrics: metrics.snapshot,
      insights: insights.map((rec) => ({
        id: rec.id,
        periodType: rec.periodType,
        periodStart: rec.periodStart.toISOString(),
        periodEnd: rec.periodEnd.toISOString(),
        summaryText: rec.summaryText,
        highlights: Array.isArray(rec.highlightsJson) ? rec.highlightsJson : [],
        disclaimerText: rec.disclaimerText,
        modelName: rec.modelName,
        generatedAt: rec.generatedAt.toISOString(),
      })),
      conversations: conversations.map((c) => ({
        id: c.id,
        title: c.title,
        updatedAt: c.updatedAt.toISOString(),
      })),
    };
  },

  async generateSummary(userId: string, periodType: InsightPeriodType) {
    await assertAiConsentGranted(userId);
    const ai = getGeminiClient();
    const { periodStart, periodEnd, snapshot } = await buildUserMetricsContext(userId);

    const prompt = `Summarize this user's ${periodType.toLowerCase()} WearSync activity data cleanly in JSON.
Metrics Snapshot (non-demo records only):
${JSON.stringify(snapshot, null, 2)}

Return a JSON object with:
- summaryText: concise informational overview (2-4 sentences)
- highlights: 2 to 3 short bullet strings grounded in the snapshot numbers.`;

    try {
      const response = await ai.models.generateContent({
        model: WEARSYNC_GEMINI_MODEL,
        contents: prompt,
        config: {
          systemInstruction: SYSTEM_INSTRUCTION,
          responseMimeType: 'application/json',
          responseSchema: {
            type: Type.OBJECT,
            properties: {
              summaryText: { type: Type.STRING },
              highlights: {
                type: Type.ARRAY,
                items: { type: Type.STRING },
              },
            },
          },
        },
      });

      const rawText = response.text?.trim();
      if (!rawText) {
        throw ApiError.badGateway('Gemini returned an empty response.', 'AI_EMPTY_RESPONSE');
      }

      const parsed = JSON.parse(rawText) as {
        summaryText?: string;
        highlights?: string[];
      };

      const summaryText = parsed.summaryText?.trim();
      if (!summaryText) {
        throw ApiError.badGateway('Gemini response missing summaryText.');
      }

      const highlights = Array.isArray(parsed.highlights)
        ? parsed.highlights.map(String).slice(0, 5)
        : [];

      const created = await prisma.aiInsightRecord.create({
        data: {
          userId,
          periodType,
          periodStart,
          periodEnd,
          summaryText,
          highlightsJson: highlights,
          disclaimerText: HEALTH_INFORMATIONAL_DISCLAIMER,
          modelName: WEARSYNC_GEMINI_MODEL,
        },
      });

      return {
        id: created.id,
        periodType: created.periodType,
        periodStart: created.periodStart.toISOString(),
        periodEnd: created.periodEnd.toISOString(),
        summaryText: created.summaryText,
        highlights,
        disclaimerText: created.disclaimerText,
        modelName: created.modelName,
        generatedAt: created.generatedAt.toISOString(),
      };
    } catch (error) {
      throw mapGeminiError(error);
    }
  },

  async getConversation(userId: string, conversationId: string) {
    const conversation = await prisma.aiConversation.findFirst({
      where: { id: conversationId, userId, deletedAt: null },
      include: {
        messages: {
          orderBy: { createdAt: 'asc' },
          take: 100,
        },
      },
    });

    if (!conversation) {
      throw ApiError.notFound('Conversation not found');
    }

    return {
      id: conversation.id,
      title: conversation.title,
      updatedAt: conversation.updatedAt.toISOString(),
      messages: conversation.messages.map((m) => ({
        id: m.id,
        role: m.role,
        content: m.content,
        isFallback: m.isFallback,
        createdAt: m.createdAt.toISOString(),
      })),
    };
  },

  async sendChatMessage(
    userId: string,
    input: { conversationId?: string; message: string },
  ) {
    await assertAiConsentGranted(userId);
    const ai = getGeminiClient();

    let conversation = input.conversationId
      ? await prisma.aiConversation.findFirst({
          where: { id: input.conversationId, userId, deletedAt: null },
          include: {
            messages: {
              orderBy: { createdAt: 'asc' },
              take: 20,
            },
          },
        })
      : null;

    if (input.conversationId && !conversation) {
      throw ApiError.notFound('Conversation not found');
    }

    const { snapshot } = await buildUserMetricsContext(userId);
    const historyLines = (conversation?.messages ?? [])
      .map((m) => `${m.role}: ${m.content}`)
      .join('\n');

    const prompt = `User Metrics Context (Last 7 Days, non-demo only):
${JSON.stringify(snapshot)}

${historyLines ? `Recent Conversation:\n${historyLines}\n\n` : ''}User Question: ${input.message}`;

    let replyText: string | undefined;
    try {
      const response = await ai.models.generateContent({
        model: WEARSYNC_GEMINI_MODEL,
        contents: prompt,
        config: {
          systemInstruction: SYSTEM_INSTRUCTION,
        },
      });
      replyText = response.text?.trim();
      if (!replyText) {
        throw ApiError.badGateway('Gemini returned an empty chat response.');
      }
    } catch (error) {
      throw mapGeminiError(error);
    }

    if (!conversation) {
      const title =
        input.message.length > 48
          ? `${input.message.slice(0, 48)}...`
          : input.message;
      const createdConv = await prisma.aiConversation.create({
        data: { userId, title },
      });
      conversation = { ...createdConv, messages: [] };
    }

    const userMsg = await prisma.aiMessage.create({
      data: {
        conversationId: conversation.id,
        userId,
        role: AiMessageRole.USER,
        content: input.message,
        isFallback: false,
      },
    });

    const assistantMsg = await prisma.aiMessage.create({
      data: {
        conversationId: conversation.id,
        userId,
        role: AiMessageRole.ASSISTANT,
        content: replyText,
        isFallback: false,
      },
    });

    await prisma.aiConversation.update({
      where: { id: conversation.id },
      data: { updatedAt: new Date() },
    });

    return {
      conversation: {
        id: conversation.id,
        title: conversation.title,
      },
      userMessage: {
        id: userMsg.id,
        role: userMsg.role,
        content: userMsg.content,
        createdAt: userMsg.createdAt.toISOString(),
      },
      assistantMessage: {
        id: assistantMsg.id,
        role: assistantMsg.role,
        content: assistantMsg.content,
        createdAt: assistantMsg.createdAt.toISOString(),
      },
      disclaimer: HEALTH_INFORMATIONAL_DISCLAIMER,
    };
  },

  async deleteConversation(userId: string, conversationId: string) {
    const existing = await prisma.aiConversation.findFirst({
      where: { id: conversationId, userId, deletedAt: null },
    });
    if (!existing) {
      throw ApiError.notFound('Conversation not found');
    }

    await prisma.aiConversation.update({
      where: { id: existing.id },
      data: { deletedAt: new Date() },
    });
  },
};
