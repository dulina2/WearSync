import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_controller.dart';
import '../data/startup_repository.dart';

final startupRepositoryProvider = Provider<StartupRepository>((ref) {
  return LocalStartupRepository();
});

/// Resolves where the app should navigate after Splash completes, hydrating
/// authenticated session state before routing to Home.
class StartupController extends AsyncNotifier<StartupDestination> {
  @override
  Future<StartupDestination> build() async {
    return resolveDestination();
  }

  Future<StartupDestination> resolveDestination({
    Duration minimumSplashDelay = const Duration(milliseconds: 1100),
  }) async {
    final repo = ref.read(startupRepositoryProvider);
    final results = await Future.wait<dynamic>([
      Future<void>.delayed(minimumSplashDelay),
      repo.hasSeenOnboarding(),
      repo.hasValidSessionToken(),
    ]);

    final seenOnboarding = results[1] as bool;
    final hasToken = results[2] as bool;

    if (!seenOnboarding) {
      return StartupDestination.onboarding;
    }

    if (hasToken) {
      final hydrated =
          await ref.read(authControllerProvider.notifier).hydrateSession();
      if (hydrated) {
        return StartupDestination.home;
      }
    }

    return StartupDestination.auth;
  }

  Future<StartupDestination> completeOnboarding() async {
    final repo = ref.read(startupRepositoryProvider);
    await repo.markOnboardingSeen();
    final hasToken = await repo.hasValidSessionToken();
    if (hasToken) {
      final hydrated =
          await ref.read(authControllerProvider.notifier).hydrateSession();
      if (hydrated) {
        state = const AsyncData(StartupDestination.home);
        return StartupDestination.home;
      }
    }
    state = const AsyncData(StartupDestination.auth);
    return StartupDestination.auth;
  }
}

final startupControllerProvider =
    AsyncNotifierProvider<StartupController, StartupDestination>(
  StartupController.new,
);
