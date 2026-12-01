import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/onboarding/data/startup_repository.dart';
import 'package:wearsync/features/onboarding/presentation/onboarding_screen.dart';
import 'package:wearsync/features/onboarding/presentation/startup_controller.dart';
import 'package:wearsync/routes/app_router.dart';

class _FakeStartupRepository implements StartupRepository {
  _FakeStartupRepository({
    this.seen = false,
    this.hasToken = false,
  });

  bool seen;
  bool hasToken;
  int markSeenCalls = 0;

  @override
  Future<bool> hasSeenOnboarding() async => seen;

  @override
  Future<bool> hasValidSessionToken() async => hasToken;

  @override
  Future<void> markOnboardingSeen() async {
    seen = true;
    markSeenCalls += 1;
  }
}

void main() {
  group('StartupController', () {
    test('routes to onboarding when onboarding has not been seen', () async {
      final repo = _FakeStartupRepository(seen: false, hasToken: true);
      final container = ProviderContainer(
        overrides: [startupRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final dest = await container
          .read(startupControllerProvider.notifier)
          .resolveDestination(minimumSplashDelay: Duration.zero);

      expect(dest, StartupDestination.onboarding);
    });

    test('routes to auth when onboarding is seen but no token exists', () async {
      final repo = _FakeStartupRepository(seen: true, hasToken: false);
      final container = ProviderContainer(
        overrides: [startupRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final dest = await container
          .read(startupControllerProvider.notifier)
          .resolveDestination(minimumSplashDelay: Duration.zero);

      expect(dest, StartupDestination.auth);
    });

    test('routes to home when onboarding is seen and token exists', () async {
      final repo = _FakeStartupRepository(seen: true, hasToken: true);
      final container = ProviderContainer(
        overrides: [startupRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final dest = await container
          .read(startupControllerProvider.notifier)
          .resolveDestination(minimumSplashDelay: Duration.zero);

      expect(dest, StartupDestination.home);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('allows advancing slides and skipping onboarding', (tester) async {
      final repo = _FakeStartupRepository(seen: false, hasToken: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [startupRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const OnboardingScreen(),
          ),
        ),
      );

      expect(find.text('Connect Compatible Wearables'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Track Daily Activity & History'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
    });

    testWidgets('SplashScreen navigates via GoRouter when resolved', (tester) async {
      final repo = _FakeStartupRepository(seen: false, hasToken: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [startupRepositoryProvider.overrideWithValue(repo)],
          child: Consumer(
            builder: (context, ref, _) {
              return MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: ref.watch(appRouterProvider),
              );
            },
          ),
        ),
      );

      expect(find.text('WearSync'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pumpAndSettle();

      expect(find.text('Connect Compatible Wearables'), findsOneWidget);
    });
  });
}
