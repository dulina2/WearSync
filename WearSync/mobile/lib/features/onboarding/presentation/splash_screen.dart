import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../routes/app_router.dart';
import '../data/startup_repository.dart';
import 'startup_controller.dart';

/// Animated WearSync splash screen performing initial onboarding and session
/// checks before redirecting to Onboarding, Auth, or Home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _navigateTo(StartupDestination destination) {
    if (!mounted) return;
    switch (destination) {
      case StartupDestination.onboarding:
        context.go(AppRoutes.onboarding);
      case StartupDestination.auth:
        context.go(AppRoutes.login);
      case StartupDestination.home:
        context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    ref.listen<AsyncValue<StartupDestination>>(
      startupControllerProvider,
      (_, next) {
        next.whenData(_navigateTo);
      },
    );

    final startupState = ref.watch(startupControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                FadeTransition(
                  opacity: disableAnimations
                      ? const AlwaysStoppedAnimation(1.0)
                      : _fadeAnimation,
                  child: ScaleTransition(
                    scale: disableAnimations
                        ? const AlwaysStoppedAnimation(1.0)
                        : _scaleAnimation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const WearSyncLogo(size: 84, showWordmark: true),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          AppConstants.appTagline,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                startupState.when(
                  data: (_) => const SizedBox(height: 24),
                  loading: () => Column(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Preparing your companion workspace...',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  error: (_, __) => WearSyncButton(
                    label: 'Continue',
                    fullWidth: false,
                    onPressed: () => context.go(AppRoutes.onboarding),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
