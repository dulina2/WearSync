import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/insights_repository.dart';
import '../domain/insights_models.dart';

final insightsRepositoryProvider = Provider<InsightsRepository>((ref) {
  return RemoteInsightsRepository(ref.watch(apiClientProvider));
});

class InsightsController extends AsyncNotifier<InsightsDashboardData> {
  @override
  Future<InsightsDashboardData> build() {
    return ref.read(insightsRepositoryProvider).fetchDashboard();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(insightsRepositoryProvider).fetchDashboard(),
    );
  }

  Future<AiInsightSummaryItem> generateWeeklySummary() async {
    final created = await ref
        .read(insightsRepositoryProvider)
        .generateSummary(periodType: 'WEEKLY');
    await refresh();
    return created;
  }

  Future<void> deleteConversation(String conversationId) async {
    await ref
        .read(insightsRepositoryProvider)
        .deleteConversation(conversationId);
    await refresh();
  }
}

final insightsControllerProvider =
    AsyncNotifierProvider<InsightsController, InsightsDashboardData>(
  InsightsController.new,
);

class AiChatState {
  const AiChatState({
    this.conversationId,
    this.title = 'WearSync AI Chat',
    this.messages = const [],
    this.isSending = false,
  });

  final String? conversationId;
  final String title;
  final List<AiChatMessage> messages;
  final bool isSending;

  AiChatState copyWith({
    String? conversationId,
    String? title,
    List<AiChatMessage>? messages,
    bool? isSending,
  }) {
    return AiChatState(
      conversationId: conversationId ?? this.conversationId,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      isSending: isSending ?? this.isSending,
    );
  }
}

class AiChatController extends AsyncNotifier<AiChatState> {
  @override
  Future<AiChatState> build() async => const AiChatState();

  Future<void> loadConversation(String conversationId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final thread = await ref
          .read(insightsRepositoryProvider)
          .fetchConversation(conversationId);
      return AiChatState(
        conversationId: thread.id,
        title: thread.title,
        messages: thread.messages,
      );
    });
  }

  void startNewConversation() {
    state = const AsyncData(AiChatState());
  }

  Future<void> sendMessage(String text) async {
    final current = state.valueOrNull ?? const AiChatState();
    state = AsyncData(current.copyWith(isSending: true));

    try {
      final responseThread = await ref
          .read(insightsRepositoryProvider)
          .sendChatMessage(
            conversationId: current.conversationId,
            message: text,
          );
      state = AsyncData(
        AiChatState(
          conversationId: responseThread.id,
          title: responseThread.title,
          messages: [...current.messages, ...responseThread.messages],
          isSending: false,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isSending: false));
      rethrow;
    }
  }
}

final aiChatControllerProvider =
    AsyncNotifierProvider<AiChatController, AiChatState>(AiChatController.new);
