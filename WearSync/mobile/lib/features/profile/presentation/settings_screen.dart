import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../domain/profile_models.dart';
import 'profile_controller.dart';

/// Phase 19 App Settings Screen: Theme, distance units, auto-sync, and legal notices.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settingsAsync = ref.watch(userSettingsControllerProvider);
    final controller = ref.read(userSettingsControllerProvider.notifier);

    Future<void> applyUpdate(UserSettingsData next) async {
      try {
        await controller.updateSettings(next);
      } catch (e) {
        if (context.mounted) {
          WearSyncFeedback.showError(
            context,
            e is AppFailure ? e.message : 'Unable to save settings.',
          );
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: settingsAsync.when(
          loading: () => ListView(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            children: const [
              WearSyncSkeleton(height: 120),
              SizedBox(height: AppSpacing.md),
              WearSyncSkeleton(height: 120),
            ],
          ),
          error: (err, _) => Padding(
            padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
            child: WearSyncErrorView(
              title: 'Unable to Load Settings',
              message: err is AppFailure ? err.message : err.toString(),
              onRetry: controller.refresh,
            ),
          ),
          data: (settings) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              children: [
                WearSyncCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Appearance', style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (sel) => applyUpdate(
                          settings.copyWith(themeMode: sel.first),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                WearSyncCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Units & Synchronization',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedButton<AppDistanceUnit>(
                        segments: AppDistanceUnit.values
                            .map(
                              (u) => ButtonSegment<AppDistanceUnit>(
                                value: u,
                                label: Text(u.displayLabel),
                              ),
                            )
                            .toList(),
                        selected: {settings.distanceUnit},
                        onSelectionChanged: (sel) => applyUpdate(
                          settings.copyWith(distanceUnit: sel.first),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto-Sync Connected Wearables'),
                        subtitle: const Text(
                          'Sync compatible Health Connect & BLE records when opening WearSync.',
                        ),
                        value: settings.autoSyncEnabled,
                        onChanged: (val) => applyUpdate(
                          settings.copyWith(autoSyncEnabled: val),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                WearSyncCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Privacy & Permissions'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(AppRoutes.privacySettings),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.notifications_outlined),
                        title: const Text('Notification Preferences'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(AppRoutes.notifications),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: const Text('Informational Notice'),
                        subtitle: const Text(AppConstants.healthDisclaimer),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
