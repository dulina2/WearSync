import request from 'supertest';

const mockGenerateContent = jest.fn();

jest.mock('@google/genai', () => ({
  GoogleGenAI: jest.fn().mockImplementation(() => ({
    models: {
      generateContent: (...args: unknown[]) => mockGenerateContent(...args),
    },
  })),
  Type: {
    OBJECT: 'OBJECT',
    STRING: 'STRING',
    ARRAY: 'ARRAY',
  },
}));

const mockUserFindFirst = jest.fn();
const mockConsentFindFirst = jest.fn();
const mockDailyFindMany = jest.fn();
const mockSleepFindMany = jest.fn();
const mockHeartRateFindMany = jest.fn();
const mockGoalFindMany = jest.fn();
const mockInsightFindMany = jest.fn();
const mockInsightCreate = jest.fn();
const mockConvFindMany = jest.fn();
const mockConvFindFirst = jest.fn();
const mockConvCreate = jest.fn();
const mockConvUpdate = jest.fn();
const mockMessageCreate = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
    },
    privacyConsent: {
      findFirst: (...args: unknown[]) => mockConsentFindFirst(...args),
    },
    dailyActivitySummary: {
      findMany: (...args: unknown[]) => mockDailyFindMany(...args),
    },
    sleepRecord: {
      findMany: (...args: unknown[]) => mockSleepFindMany(...args),
    },
    heartRateRecord: {
      findMany: (...args: unknown[]) => mockHeartRateFindMany(...args),
    },
    activityGoal: {
      findMany: (...args: unknown[]) => mockGoalFindMany(...args),
    },
    aiInsightRecord: {
      findMany: (...args: unknown[]) => mockInsightFindMany(...args),
      create: (...args: unknown[]) => mockInsightCreate(...args),
    },
    aiConversation: {
      findMany: (...args: unknown[]) => mockConvFindMany(...args),
      findFirst: (...args: unknown[]) => mockConvFindFirst(...args),
      create: (...args: unknown[]) => mockConvCreate(...args),
      update: (...args: unknown[]) => mockConvUpdate(...args),
    },
    aiMessage: {
      create: (...args: unknown[]) => mockMessageCreate(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { env } from '../src/config/env';
import { HEALTH_INFORMATIONAL_DISCLAIMER } from '../src/services/healthMetrics.service';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 18 AI Insights Endpoints', () => {
  const app = createApp();
  const validToken = signAccessToken({
    sub: 'user-1',
    email: 'alex@example.com',
    role: 'USER',
  });

  beforeEach(() => {
    jest.clearAllMocks();
    env.GEMINI_API_KEY = 'test-server-gemini-key';
    mockUserFindFirst.mockResolvedValue({
      id: 'user-1',
      email: 'alex@example.com',
      role: 'USER',
    });
    mockConsentFindFirst.mockResolvedValue({
      granted: true,
      revokedAt: null,
    });
    mockDailyFindMany.mockResolvedValue([
      {
        totalSteps: 8400,
        totalActiveMinutes: 52,
        totalDistanceMeters: 6200,
      },
    ]);
    mockSleepFindMany.mockResolvedValue([]);
    mockHeartRateFindMany.mockResolvedValue([]);
    mockGoalFindMany.mockResolvedValue([]);
  });

  it('requires authentication for /api/insights', async () => {
    const res = await request(app).get('/api/insights');
    expect(res.status).toBe(401);
  });

  it('POST /api/insights/summary enforces AI consent and rejects when revoked', async () => {
    mockConsentFindFirst.mockResolvedValueOnce({
      granted: false,
      revokedAt: new Date('2026-12-01T00:00:00.000Z'),
    });

    const res = await request(app)
      .post('/api/insights/summary')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ periodType: 'WEEKLY' });

    expect(res.status).toBe(403);
    expect(mockGenerateContent).not.toHaveBeenCalled();
  });

  it('POST /api/insights/summary returns 503 when GEMINI_API_KEY is missing (no fake outputs)', async () => {
    env.GEMINI_API_KEY = undefined;
    delete process.env.GEMINI_API_KEY;

    const res = await request(app)
      .post('/api/insights/summary')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ periodType: 'WEEKLY' });

    expect(res.status).toBe(503);
    expect(res.body.error.code).toBe('AI_KEY_MISSING');
  });

  it('POST /api/insights/summary generates and persists summary via gemini-4-hydrogen', async () => {
    mockGenerateContent.mockResolvedValue({
      text: JSON.stringify({
        summaryText: 'You recorded 8,400 steps and 52 active minutes across 1 active day.',
        highlights: ['8,400 total steps logged', '52 active minutes completed'],
      }),
    });
    mockInsightCreate.mockResolvedValue({
      id: 'ins-1',
      periodType: 'WEEKLY',
      periodStart: new Date('2026-11-25T00:00:00.000Z'),
      periodEnd: new Date('2026-12-01T00:00:00.000Z'),
      summaryText: 'You recorded 8,400 steps and 52 active minutes across 1 active day.',
      highlightsJson: ['8,400 total steps logged', '52 active minutes completed'],
      disclaimerText: HEALTH_INFORMATIONAL_DISCLAIMER,
      modelName: 'gemini-4-hydrogen',
      generatedAt: new Date('2026-12-01T10:00:00.000Z'),
    });

    const res = await request(app)
      .post('/api/insights/summary')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ periodType: 'WEEKLY' });

    expect(res.status).toBe(201);
    expect(res.body.insight.modelName).toBe('gemini-4-hydrogen');
    expect(res.body.insight.disclaimerText).toBe(HEALTH_INFORMATIONAL_DISCLAIMER);
    expect(mockGenerateContent).toHaveBeenCalledWith(
      expect.objectContaining({
        model: 'gemini-4-hydrogen',
      }),
    );
  });

  it('POST /api/insights/chat persists USER and ASSISTANT messages scoped to user-1', async () => {
    mockConvCreate.mockResolvedValue({
      id: 'conv-1',
      title: 'How were my steps this week?',
    });
    mockGenerateContent.mockResolvedValue({
      text: 'You logged 8,400 steps this week across 1 recorded day.',
    });
    mockMessageCreate
      .mockResolvedValueOnce({
        id: 'm-1',
        role: 'USER',
        content: 'How were my steps this week?',
        createdAt: new Date('2026-12-01T10:00:00.000Z'),
      })
      .mockResolvedValueOnce({
        id: 'm-2',
        role: 'ASSISTANT',
        content: 'You logged 8,400 steps this week across 1 recorded day.',
        createdAt: new Date('2026-12-01T10:00:01.000Z'),
      });
    mockConvUpdate.mockResolvedValue({});

    const res = await request(app)
      .post('/api/insights/chat')
      .set('Authorization', `Bearer ${validToken}`)
      .send({ message: 'How were my steps this week?' });

    expect(res.status).toBe(201);
    expect(res.body.conversation.id).toBe('conv-1');
    expect(res.body.assistantMessage.content).toContain('8,400 steps');
    expect(res.body.disclaimer).toBe(HEALTH_INFORMATIONAL_DISCLAIMER);
  });
});
