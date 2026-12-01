import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/dashboard/data/dashboard_repository.dart';
import 'package:wearsync/features/dashboard/domain/dashboard_models.dart';
import 'package:wearsync/features/dashboard/presentation/dashboard_controller.dart';
import 'package:wearsync/features/dashboard/presentation/home_screen.dart';

class _FakeDashboardRepository implements DashboardRepository {
  _FakeDashboardRepository({this.returnEmpty = false});

  final bool returnEmpty;

  @override
  DashboardSummary buildDemoPreview(DashboardTimeframe timeframe) {
    return DashboardSummary.demoSample(timeframe);
  }

  @override
  Future<DashboardSummary> fetchSummary(DashboardTimeframe timeframe) async {
    if (returnEmpty) {
      return DashboardSummary(
        timeframe: timeframe,
        totalSteps: 0,
        totalDistanceMeters: 0,
        totalActiveMinutes: 0,
        dailyStepGoal: 10000,
        provenance: DataProvenance.manual,
        isDemo: false,
        series: const [],
        recentRecords: const [],
      );
    }

    return DashboardSummary(
      timeframe: timeframe,
      totalSteps: timeframe == DashboardTimeframe.yesterday ? 9050 : 6200,
      totalDistanceMeters: 4650,
      totalActiveMinutes: 42,
      dailyStepGoal: 10000,
      provenance: DataProvenance.healthConnect,
      isDemo: false,
      series: const [],
      recentRecords: const [],
      lastSyncedLabel: '2m ago',
    );
  }
}

void main() {
  group('Phase 10 HomeScreen Dashboard', () {
    testWidgets('displays real summary and switches between Today and Yesterday',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider
                .overrideWithValue(_FakeDashboardRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('6,200'), findsOneWidget);
      expect(find.textContaining('Source: Health Connect'), findsWidgets);

      await tester.tap(find.text('Yesterday'));
      await tester.pumpAndSettle();
      expect(find.text('9,050'), findsOneWidget);
    });

    testWidgets('shows empty state and explicitly labeled Demo Data when toggled',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider
                .overrideWithValue(_FakeDashboardRepository(returnEmpty: true)),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('No Activity Recorded Yet'), findsOneWidget);

      await tester.tap(find.text('Preview Demo Data'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Demo Data Preview active — sample values are not real wearable measurements.',
        ),
        findsOneWidget,
      );
      expect(find.text('7,420'), findsOneWidget);
    });
  });
}
