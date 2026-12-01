import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import 'insights_controller.dart';

/// Phase 18 Conversational AI Chat Screen backed by the server-side Gemini proxy.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key, this.conversationId});

  final String? conversationId;

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _inputController = TextEditingController();

  static const _starterPrompts = [
    'Summarize my steps this week',
    'How was my sleep trend?',
    'Am I meeting my active-minute goal?',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final ctrl = ref.read(aiChatControllerProvider.notifier);
      if (widget.conversationId != null && widget.conversationId!.isNotEmpty) {
        ctrl.loadConversation(widget.conversationId!);
      } else {
        ctrl.startNewConversation();
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _send([String? overrideText]) async {
    final text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty) return;
    _inputController.clear();
    try {
      await ref.read(aiChatControllerProvider.notifier).sendMessage(text);
    } catch (e) {
      if (mounted) {
        WearSyncFeedback.showError(
          context,
          e is AppFailure ? e.message : 'Unable to reach WearSync AI service.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chatAsync = ref.watch(aiChatControllerProvider);
    final stateData = chatAsync.valueOrNull ?? const AiChatState();

    return Scaffold(
      appBar: AppBar(
        title: Text(stateData.title),
        actions: [
          IconButton(
            tooltip: 'New Chat',
            onPressed: () =>
                ref.read(aiChatControllerProvider.notifier).startNewConversation(),
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: AppSpacing.xs,
              ),
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              child: Text(
                AppConstants.healthDisclaimer,
                style: theme.textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: chatAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                  child: WearSyncErrorView(
                    title: 'Unable to Load Chat',
                    message: err is AppFailure ? err.message : err.toString(),
                    onRetry: widget.conversationId != null
                        ? () => ref
                            .read(aiChatControllerProvider.notifier)
                            .loadConversation(widget.conversationId!)
                        : null,
                  ),
                ),
                data: (chat) {
                  if (chat.messages.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                      children: [
                        const SizedBox(height: AppSpacing.md),
                        const WearSyncEmptyView(
                          icon: Icons.auto_awesome_outlined,
                          title: 'Ask About Your Own Records',
                          message:
                              'Ask informational questions about your synced steps, sleep duration, or active minutes.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Suggested Prompts',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: _starterPrompts
                              .map(
                                (p) => ActionChip(
                                  label: Text(p),
                                  onPressed:
                                      chat.isSending ? null : () => _send(p),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
                    itemCount: chat.messages.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, idx) {
                      final msg = chat.messages[idx];
                      return Align(
                        alignment: msg.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: msg.isUser
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(AppRadii.lg),
                              border: msg.isUser
                                  ? null
                                  : Border.all(
                                      color: theme.colorScheme.outline
                                          .withValues(alpha: 0.4),
                                    ),
                            ),
                            child: Text(
                              msg.content,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: msg.isUser
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            if (stateData.isSending)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      enabled: !stateData.isSending,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask about your weekly trends...',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: stateData.isSending ? null : () => _send(),
                    icon: const Icon(Icons.send_outlined),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
