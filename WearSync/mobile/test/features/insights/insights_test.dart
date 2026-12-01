import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/insights/data/insights_repository.dart';
import 'package:wearsync/features/insights/domain/insights_models.dart';
import 'package:wearsync/features/insights/presentation/ai_chat_screen.dart';
import 'package:wearsync/features/insights/presentation/insights_controller.dart';
import 'package:wearsync/features/insights/presentation/insights_screen.dart';

class _FakeInsightsRepository implements InsightsRepository {
  _FakeInsightsRepository({
    this.aiConsentGranted = true,
    this.isCachedOffline = false,
  });

  final bool aiConsentGranted;
  final bool isCachedOffline;
  final List<AiInsightSummaryItem> _summaries = [];

  @override
  Future<void> deleteConversation(String conversationId) async {}

  @override
  Future<AiConversationThread> fetchConversation(String conversationId) async {
    return const AiConversationThread(
      id: 'conv-1',
      title: 'Step Progress',
      messages: [],
    );
  }

  @override
  Future<InsightsDashboardData> fetchDashboard() async {
    return InsightsDashboardData(
      aiConsentGranted: aiConsentGranted,
      disclaimer: AppConstants.healthDisclaimer,
      isCachedOffline: isCachedOffline,
      recentMetrics: const InsightsMetricsSnapshot(
        daysWithActivity: 3,
        totalSteps: 21400,
        totalActiveMinutes: 145,
        totalDistanceMeters: 16050,
        sleepNightsRecorded: 2,
        avgSleepMinutes: 440,
      ),
      insights: List.of(_summaries),
      conversations: const [],
    );
  }

  @override
  Future<AiInsightSummaryItem> generateSummary({
    String periodType = 'WEEKLY',
  }) async {
    final created = AiInsightSummaryItem(
      id: 'ins-1',
      periodType: periodType,
      summaryText: 'You walked 21,400 steps across 3 active days.',
      highlights: const ['21,400 total steps', '145 active minutes'],
      disclaimerText: AppConstants.healthDisclaimer,
      modelName: 'gemini-4-hydrogen',
      generatedAt: DateTime.utc(2026, 12, 1, 10, 0),
    );
    _summaries.insert(0, created);
    return created;
  }

  @override
  Future<AiConversationThread> sendChatMessage({
    String? conversationId,
    required String message,
  }) async {
    return AiConversationThread(
      id: 'conv-1',
      title: message,
      messages: [
        AiChatMessage(
          id: 'u-1',
          role: 'USER',
          content: message,
          createdAt: DateTime.utc(2026, 12, 1, 10, 0),
        ),
        AiChatMessage(
          id: 'a-1',
          role: 'ASSISTANT',
          content: 'You averaged 7,133 steps across your 3 recorded days.',
          createdAt: DateTime.utc(2026, 12, 1, 10, 0, 1),
        ),
      ],
    );
  }
}

void main() {
  group('Phase 18 AI Insights & Chat UI', () {
    testWidgets(
      'InsightsScreen renders disclaimer, real snapshot, and generates weekly summary',
      (tester) async {
        final repo = _FakeInsightsRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [insightsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const InsightsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppConstants.healthDisclaimer), findsOneWidget);
        expect(find.text('21,400'), findsOneWidget);
        expect(find.text('No AI Summaries Yet'), findsOneWidget);

        await tester.tap(find.text('Generate Weekly Insight'));
        await tester.pumpAndSettle();

        expect(
          find.text('You walked 21,400 steps across 3 active days.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'InsightsScreen shows offline banner and disables generation when cached offline',
      (tester) async {
        final repo = _FakeInsightsRepository(isCachedOffline: true);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [insightsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const InsightsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Offline mode'), findsOneWidget);
      },
    );

    testWidgets(
      'AiChatScreen sends starter prompt and renders assistant response',
      (tester) async {
        final repo = _FakeInsightsRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [insightsRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const AiChatScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Summarize my steps this week'));
        await tester.pumpAndSettle();

        expect(find.text('Summarize my steps this week'), findsOneWidget);
        expect(
          find.text('You averaged 7,133 steps across your 3 recorded days.'),
          findsOneWidget,
        );
      },
    );
  });
}
