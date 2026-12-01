import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/auth/data/auth_repository.dart';
import 'package:wearsync/features/auth/domain/auth_models.dart';
import 'package:wearsync/features/auth/presentation/auth_controller.dart';
import 'package:wearsync/features/activity/data/activity_repository.dart';
import 'package:wearsync/features/activity/domain/activity_models.dart';
import 'package:wearsync/features/activity/presentation/activity_controller.dart';
import 'package:wearsync/features/dashboard/data/dashboard_repository.dart';
import 'package:wearsync/features/dashboard/domain/dashboard_models.dart';
import 'package:wearsync/features/dashboard/presentation/dashboard_controller.dart';
import 'package:wearsync/features/devices/data/device_repository.dart';
import 'package:wearsync/features/devices/domain/device_models.dart';
import 'package:wearsync/features/devices/presentation/devices_controller.dart';
import 'package:wearsync/features/insights/data/insights_repository.dart';
import 'package:wearsync/features/insights/domain/insights_models.dart';
import 'package:wearsync/features/insights/presentation/insights_controller.dart';
import 'package:wearsync/routes/app_router.dart';

class _TestAuthRepository implements AuthRepository {
  @override
  Future<bool> hasStoredSession() async => false;

  @override
  Future<AuthUser?> fetchCurrentUser() async => null;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    return AuthUser(id: 'u1', email: email, fullName: 'Alex Morgan');
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthUser> register(RegisterRequest request) async {
    return AuthUser(id: 'u1', email: request.email, fullName: request.fullName);
  }

  @override
  Future<String> requestPasswordReset({required String email}) async => 'ok';

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {}
}

class _TestDashboardRepository implements DashboardRepository {
  @override
  DashboardSummary buildDemoPreview(DashboardTimeframe timeframe) {
    return DashboardSummary.demoSample(timeframe);
  }

  @override
  Future<DashboardSummary> fetchSummary(DashboardTimeframe timeframe) async {
    return DashboardSummary(
      timeframe: timeframe,
      totalSteps: 4500,
      totalDistanceMeters: 3375,
      totalActiveMinutes: 32,
      dailyStepGoal: 10000,
      provenance: DataProvenance.manual,
      isDemo: false,
      series: const [],
      recentRecords: const [],
    );
  }
}

class _TestDeviceRepository implements DeviceRepository {
  @override
  Future<WearableDevice> disconnectDevice(String deviceId) async {
    throw UnimplementedError();
  }

  @override
  Future<WearableDevice> getDeviceDetail(String deviceId) async {
    throw UnimplementedError();
  }

  @override
  Future<List<WearableDevice>> listDevices() async => const [];

  @override
  Future<WearableDevice> reconnectDevice(String deviceId) async {
    throw UnimplementedError();
  }

  @override
  Future<WearableDevice> registerDevice(CreateDeviceInput input) async {
    throw UnimplementedError();
  }

  @override
  Future<void> removeDevice(String deviceId) async {}

  @override
  Future<WearableDevice> syncDevice(String deviceId, {int recordsSynced = 0}) async {
    throw UnimplementedError();
  }
}

class _TestActivityRepository implements ActivityRepository {
  @override
  Future<ActivityRecordItem> createManualActivity(
    CreateManualActivityInput input,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<WorkoutRecordItem> createManualWorkout(
    CreateManualWorkoutInput input,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteActivityRecord(String id) async {}

  @override
  Future<ActivityHistoryPage> fetchHistory({
    int page = 1,
    int limit = 20,
    ActivityDateRangeFilter range = ActivityDateRangeFilter.last30Days,
    DataProvenance? sourceFilter,
  }) async {
    return const ActivityHistoryPage(
      records: [],
      workouts: [],
      pagination: ActivityPagination(page: 1, limit: 20, total: 0, totalPages: 1),
    );
  }

  @override
  Future<ActivityRecordItem> getRecordDetail(String id) async {
    throw UnimplementedError();
  }
}

class _TestInsightsRepository implements InsightsRepository {
  @override
  Future<void> deleteConversation(String conversationId) async {}

  @override
  Future<AiConversationThread> fetchConversation(String conversationId) async {
    throw UnimplementedError();
  }

  @override
  Future<InsightsDashboardData> fetchDashboard() async {
    return const InsightsDashboardData(
      aiConsentGranted: true,
      disclaimer: AppConstants.healthDisclaimer,
      recentMetrics: InsightsMetricsSnapshot(
        daysWithActivity: 0,
        totalSteps: 0,
        totalActiveMinutes: 0,
        totalDistanceMeters: 0,
        sleepNightsRecorded: 0,
      ),
      insights: [],
      conversations: [],
    );
  }

  @override
  Future<AiInsightSummaryItem> generateSummary({
    String periodType = 'WEEKLY',
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<AiConversationThread> sendChatMessage({
    String? conversationId,
    required String message,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  group('Phase 9 GoRouter & State Management', () {
    testWidgets('redirects unauthenticated navigation from /home to /login',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_TestAuthRepository()),
            dashboardRepositoryProvider
                .overrideWithValue(_TestDashboardRepository()),
            deviceRepositoryProvider.overrideWithValue(_TestDeviceRepository()),
            activityRepositoryProvider
                .overrideWithValue(_TestActivityRepository()),
            insightsRepositoryProvider
                .overrideWithValue(_TestInsightsRepository()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              );
            },
          ),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.text('Sign in to WearSync'), findsOneWidget);
    });

    testWidgets('switches across all 5 bottom navigation tabs when authenticated',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_TestAuthRepository()),
            dashboardRepositoryProvider
                .overrideWithValue(_TestDashboardRepository()),
            deviceRepositoryProvider.overrideWithValue(_TestDeviceRepository()),
            activityRepositoryProvider
                .overrideWithValue(_TestActivityRepository()),
            insightsRepositoryProvider
                .overrideWithValue(_TestInsightsRepository()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              );
            },
          ),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      await container
          .read(authControllerProvider.notifier)
          .login(email: 'alex@example.com', password: 'Password1!');
      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.text('Alex Morgan'), findsOneWidget);

      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();
      expect(find.text('No Activity Logged Yet'), findsOneWidget);

      await tester.tap(find.text('Devices'));
      await tester.pumpAndSettle();
      expect(find.text('No Wearables Paired Yet'), findsOneWidget);

      await tester.tap(find.text('Insights'));
      await tester.pumpAndSettle();
      expect(find.text('Informational AI Insights'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Alex Morgan'), findsOneWidget);
    });

    testWidgets('uses NavigationRail on tablet viewports >= 840dp wide',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_TestAuthRepository()),
            dashboardRepositoryProvider
                .overrideWithValue(_TestDashboardRepository()),
            deviceRepositoryProvider.overrideWithValue(_TestDeviceRepository()),
            activityRepositoryProvider
                .overrideWithValue(_TestActivityRepository()),
            insightsRepositoryProvider
                .overrideWithValue(_TestInsightsRepository()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(appRouterProvider);
              return MaterialApp.router(
                theme: AppTheme.light,
                routerConfig: router,
              );
            },
          ),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      await container
          .read(authControllerProvider.notifier)
          .login(email: 'alex@example.com', password: 'Password1!');
      container.read(appRouterProvider).go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });
}
