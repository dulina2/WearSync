import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/offline/offline_sync_queue.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/widgets/widgets.dart';
import '../providers/connectivity_provider.dart';

/// Persistent 5-tab Material 3 NavigationBar shell for WearSync with global
/// connectivity monitoring and queued offline retry controls.
class MainShellScaffold extends ConsumerWidget {
  const MainShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(offlineSyncCoordinatorProvider);
    final isOnline = ref.watch(connectivityStreamProvider).valueOrNull ?? true;
    final queueState = ref.watch(offlineSyncQueueProvider).valueOrNull ??
        const OfflineSyncQueueState();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final showQueueBanner = queueState.hasPending || !isOnline;
    final useRail = MediaQuery.sizeOf(context).width >= 840;

    final bodyContent = Column(
      children: [
        if (showQueueBanner)
          SafeArea(
            bottom: false,
            child: WearSyncResponsiveBody(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  AppSpacing.xs,
                  AppSpacing.screenHorizontal,
                  0,
                ),
                child: WearSyncOfflineBanner(
                  isOffline: !isOnline,
                  pendingCount: queueState.pendingCount,
                  isSyncing: queueState.isFlushing,
                  onRetrySync: () async {
                    final result = await ref
                        .read(offlineSyncQueueProvider.notifier)
                        .flushQueue();
                    if (context.mounted && result.succeededCount > 0) {
                      WearSyncFeedback.showSuccess(
                        context,
                        'Synced ${result.succeededCount} queued ${result.succeededCount == 1 ? 'record' : 'records'}.',
                      );
                    }
                  },
                ),
              ),
            ),
          ),
        Expanded(
          child: WearSyncResponsiveBody(
            child: navigationShell,
          ),
        ),
      ],
    );

    return Scaffold(
      body: useRail
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _onDestinationSelected,
                  labelType: NavigationRailLabelType.all,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: WearSyncLogo(size: 36),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home),
                      label: Text('Home'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.directions_walk_outlined),
                      selectedIcon: Icon(Icons.directions_walk),
                      label: Text('Activity'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.watch_outlined),
                      selectedIcon: Icon(Icons.watch),
                      label: Text('Devices'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.auto_awesome_outlined),
                      selectedIcon: Icon(Icons.auto_awesome),
                      label: Text('Insights'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: Text('Profile'),
                    ),
                  ],
                ),
                VerticalDivider(width: 1, thickness: 1, color: borderColor),
                Expanded(child: bodyContent),
              ],
            )
          : bodyContent,
      bottomNavigationBar: useRail
          ? null
          : Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: _onDestinationSelected,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.directions_walk_outlined),
                    selectedIcon: Icon(Icons.directions_walk),
                    label: 'Activity',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.watch_outlined),
                    selectedIcon: Icon(Icons.watch),
                    label: 'Devices',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.auto_awesome_outlined),
                    selectedIcon: Icon(Icons.auto_awesome),
                    label: 'Insights',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
    );
  }
}
