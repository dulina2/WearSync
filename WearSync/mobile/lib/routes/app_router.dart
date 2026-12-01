import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/activity/presentation/activity_detail_screen.dart';
import '../features/activity/presentation/activity_history_screen.dart';
import '../features/activity/presentation/activity_screen.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/dashboard/presentation/home_screen.dart';
import '../features/devices/presentation/device_detail_screen.dart';
import '../features/devices/presentation/device_pair_screen.dart';
import '../features/devices/presentation/devices_screen.dart';
import '../features/goals/presentation/goals_screen.dart';
import '../features/health/presentation/heart_rate_screen.dart';
import '../features/health/presentation/sleep_screen.dart';
import '../features/insights/presentation/ai_chat_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/onboarding/presentation/splash_screen.dart';
import '../features/profile/presentation/edit_profile_screen.dart';
import '../features/profile/presentation/privacy_settings_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/profile/presentation/settings_screen.dart';
import '../features/wearables/presentation/ble_scanner_screen.dart';
import '../features/wearables/presentation/health_connect_screen.dart';
import 'main_shell_scaffold.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // 5 Bottom Navigation Tabs
  static const String home = '/home';
  static const String activity = '/activity';
  static const String devices = '/devices';
  static const String insights = '/insights';
  static const String profile = '/profile';

  // Secondary Routes
  static const String activityHistory = '/activity/history';
  static const String activityDetail = '/activity/:id';
  static const String goals = '/goals';
  static const String devicePair = '/devices/pair';
  static const String deviceDetail = '/devices/:id';
  static const String healthConnect = '/wearables/health-connect';
  static const String bleScanner = '/wearables/ble-scan';
  static const String heartRate = '/health/heart-rate';
  static const String sleep = '/health/sleep';
  static const String aiChat = '/insights/chat';
  static const String notifications = '/notifications';
  static const String editProfile = '/profile/edit';
  static const String settings = '/settings';
  static const String privacySettings = '/settings/privacy';
}

/// Bridges Riverpod AuthState changes to GoRouter's refreshListenable.
class RouterAuthListenable extends ChangeNotifier {
  RouterAuthListenable(this._ref) {
    _ref.listen(authControllerProvider, (_, __) {
      notifyListeners();
    });
  }

  final Ref _ref;
}

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final listenable = RouterAuthListenable(ref);
  ref.onDispose(listenable.dispose);

  const publicRoutes = {
    AppRoutes.splash,
    AppRoutes.onboarding,
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
  };

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: listenable,
    redirect: (context, state) {
      final isAuthenticated = ref.read(authControllerProvider).isAuthenticated;
      final location = state.matchedLocation;
      final isPublic = publicRoutes.contains(location);

      if (!isAuthenticated && !isPublic) {
        return AppRoutes.login;
      }

      if (isAuthenticated &&
          (location == AppRoutes.login ||
              location == AppRoutes.register ||
              location == AppRoutes.forgotPassword)) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // 5-Tab Persistent Bottom Navigation Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.activity,
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.devices,
                builder: (context, state) => const DevicesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.insights,
                builder: (context, state) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // Secondary Feature Routes
      GoRoute(
        path: AppRoutes.activityHistory,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ActivityHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.activityDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ActivityDetailScreen(
          activityId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.goals,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GoalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.devicePair,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DevicePairScreen(),
      ),
      GoRoute(
        path: AppRoutes.deviceDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => DeviceDetailScreen(
          deviceId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: AppRoutes.healthConnect,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HealthConnectScreen(),
      ),
      GoRoute(
        path: AppRoutes.bleScanner,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const BleScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.heartRate,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HeartRateScreen(),
      ),
      GoRoute(
        path: AppRoutes.sleep,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SleepScreen(),
      ),
      GoRoute(
        path: AppRoutes.aiChat,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => AiChatScreen(
          conversationId: state.uri.queryParameters['conversationId'],
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacySettings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PrivacySettingsScreen(),
      ),
    ],
  );
});
