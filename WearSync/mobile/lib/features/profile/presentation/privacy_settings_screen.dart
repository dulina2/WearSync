import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../domain/profile_models.dart';
import 'profile_controller.dart';

/// Phase 19 Privacy & Permissions Screen: granular consent revocation and
/// soft account deletion.
class PrivacySettingsScreen extends ConsumerWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final consentsAsync = ref.watch(privacyConsentsControllerProvider);
    final controller = ref.read(privacyConsentsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & Permissions')),
      body: SafeArea(
        child: consentsAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: const [
              WearSyncSkeleton(height: 180),
              SizedBox(height: AppSpacing.md),
              WearSyncSkeleton(height: 72),
            ],
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: WearSyncErrorView(
              title: 'Unable to Load Privacy Consents',
              message: err is AppFailure ? err.message : err.toString(),
              onRetry: controller.refresh,
            ),
          ),
          data: (consents) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                Text(
                  'Data & Feature Consents',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Revoking optional consents immediately stops future AI processing or sensor syncing without deleting your account.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                WearSyncCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < consents.length; i++) ...[
                        if (i > 0) const Divider(),
                        _ConsentTile(
                          item: consents[i],
                          onChanged: consents[i].consentType.canRevokeInApp
                              ? (val) async {
                                  try {
                                    await controller.setConsent(
                                      consents[i].consentType,
                                      val,
                                    );
                                    if (context.mounted) {
                                      WearSyncFeedback.showSuccess(
                                        context,
                                        '${consents[i].consentType.title} ${val ? 'enabled' : 'revoked'}.',
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      WearSyncFeedback.showError(
                                        context,
                                        e is AppFailure
                                            ? e.message
                                            : 'Unable to update consent.',
                                      );
                                    }
                                  }
                                }
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                WearSyncButton(
                  label: 'Delete Account',
                  variant: WearSyncButtonVariant.destructive,
                  icon: Icons.delete_forever_outlined,
                  onPressed: () async {
                    final confirmed = await showWearSyncConfirmDialog(
                      context,
                      title: 'Delete WearSync Account?',
                      message:
                          'This deactivates your account and revokes all active sessions across devices.',
                      confirmLabel: 'Delete Account',
                      isDestructive: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    try {
                      await controller.deleteAccount();
                      if (context.mounted) {
                        context.go(AppRoutes.login);
                      }
                    } catch (e) {
                      if (context.mounted) {
                        WearSyncFeedback.showError(
                          context,
                          e is AppFailure
                              ? e.message
                              : 'Unable to delete account.',
                        );
                      }
                    }
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ConsentTile extends StatelessWidget {
  const _ConsentTile({
    required this.item,
    required this.onChanged,
  });

  final PrivacyConsentItem item;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(item.consentType.title),
      subtitle: Text(
        '${item.consentType.description} (Policy v${item.policyVersion})',
      ),
      value: item.granted,
      onChanged: onChanged,
    );
  }
}
