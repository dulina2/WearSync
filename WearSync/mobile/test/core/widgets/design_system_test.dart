import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/theme/app_colors.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/core/widgets/widgets.dart';

double _relativeLuminance(Color color) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(color.r) +
      0.7152 * linearize(color.g) +
      0.0722 * linearize(color.b);
}

double _contrastRatio(Color foreground, Color background) {
  final l1 = _relativeLuminance(foreground);
  final l2 = _relativeLuminance(background);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('WearSync Design System Widgets', () {
    testWidgets('WearSyncButton renders label and handles tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: WearSyncButton(
              label: 'Connect Watch',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Connect Watch'), findsOneWidget);
      await tester.tap(find.text('Connect Watch'));
      expect(tapped, isTrue);
    });

    testWidgets('WearSyncButton disables tap while loading', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: WearSyncButton(
              label: 'Syncing',
              isLoading: true,
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(WearSyncButton));
      expect(tapped, isFalse);
    });

    testWidgets('WearSyncTextField toggles password visibility', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: WearSyncTextField(
              label: 'Password',
              isPassword: true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('DataSourceLabel shows Demo Data attribution', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: DataSourceLabel(
              provenance: DataProvenance.demo,
              syncedAtLabel: 'Sample',
            ),
          ),
        ),
      );

      expect(find.text('Source: Demo Data · Sample'), findsOneWidget);
    });

    test('AppColors meet WCAG AA 4.5:1 contrast ratios in Light and Dark themes',
        () {
      expect(
        _contrastRatio(AppColors.textPrimaryLight, AppColors.backgroundLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.textSecondaryLight, AppColors.backgroundLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.textSecondaryLight, AppColors.cardLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(Colors.white, AppColors.secondary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.warningLight, AppColors.cardLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.textPrimaryDark, AppColors.backgroundDark),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(AppColors.textSecondaryDark, AppColors.cardDark),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets('WearSyncSkeleton honors disableAnimations reduced motion',
        (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: WearSyncSkeleton(height: 48),
            ),
          ),
        ),
      );

      expect(find.byType(WearSyncSkeleton), findsOneWidget);
      expect(find.byType(FadeTransition), findsNothing);
    });

    testWidgets('WearSyncResponsiveBody constrains width on tablet screens',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: WearSyncResponsiveBody(
              child: SizedBox(key: Key('responsive-child'), height: 40),
            ),
          ),
        ),
      );

      final size = tester.getSize(find.byKey(const Key('responsive-child')));
      expect(size.width, 720);
    });
  });
}
