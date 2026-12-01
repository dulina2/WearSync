import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/features/auth/data/auth_repository.dart';
import 'package:wearsync/features/auth/domain/auth_models.dart';
import 'package:wearsync/features/auth/presentation/auth_controller.dart';
import 'package:wearsync/features/profile/data/profile_repository.dart';
import 'package:wearsync/features/profile/domain/profile_models.dart';
import 'package:wearsync/features/profile/presentation/edit_profile_screen.dart';
import 'package:wearsync/features/profile/presentation/privacy_settings_screen.dart';
import 'package:wearsync/features/profile/presentation/profile_controller.dart';
import 'package:wearsync/features/profile/presentation/settings_screen.dart';
import 'package:wearsync/providers/theme_provider.dart';
import 'package:wearsync/routes/app_router.dart';

class _FakeAuthRepository implements AuthRepository {
  bool loggedOut = false;

  @override
  Future<AuthUser?> fetchCurrentUser() async {
    if (loggedOut) return null;
    return const AuthUser(
      id: 'u1',
      email: 'alex@wearsync.dev',
      fullName: 'Alex Morgan',
      timezone: 'UTC',
    );
  }

  @override
  Future<bool> hasStoredSession() async => !loggedOut;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    loggedOut = false;
    return AuthUser(id: 'u1', email: email, fullName: 'Alex Morgan');
  }

  @override
  Future<void> logout() async {
    loggedOut = true;
  }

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

class _FakeProfileRepository implements ProfileRepository {
  UserProfileDetails profile = const UserProfileDetails(
    id: 'u1',
    email: 'alex@wearsync.dev',
    fullName: 'Alex Morgan',
    timezone: 'UTC',
    heightCm: 175,
    weightKg: 70.5,
  );

  UserSettingsData settings = const UserSettingsData(
    themeMode: ThemeMode.system,
    locale: 'en',
    distanceUnit: AppDistanceUnit.km,
    autoSyncEnabled: true,
  );

  List<PrivacyConsentItem> consents = [
    PrivacyConsentItem(
      consentType: PrivacyConsentType.terms,
      granted: true,
      policyVersion: '2026.1',
      updatedAt: DateTime.utc(2026, 1, 1),
    ),
    PrivacyConsentItem(
      consentType: PrivacyConsentType.aiProcessing,
      granted: true,
      policyVersion: '2026.1',
      updatedAt: DateTime.utc(2026, 1, 1),
    ),
    PrivacyConsentItem(
      consentType: PrivacyConsentType.bluetooth,
      granted: true,
      policyVersion: '2026.1',
      updatedAt: DateTime.utc(2026, 1, 1),
    ),
  ];

  UpdateProfileInput? lastProfileUpdate;
  UserSettingsData? lastSettingsUpdate;
  PrivacyConsentType? lastUpdatedConsentType;
  bool? lastUpdatedConsentGranted;
  bool accountDeleted = false;

  @override
  Future<UserProfileDetails> fetchProfile() async => profile;

  @override
  Future<UserProfileDetails> updateProfile(UpdateProfileInput input) async {
    lastProfileUpdate = input;
    profile = UserProfileDetails(
      id: profile.id,
      email: profile.email,
      fullName: input.fullName,
      timezone: input.timezone,
      heightCm: input.heightCm,
      weightKg: input.weightKg,
    );
    return profile;
  }

  @override
  Future<UserSettingsData> fetchSettings() async => settings;

  @override
  Future<UserSettingsData> updateSettings(UserSettingsData next) async {
    lastSettingsUpdate = next;
    settings = next;
    return settings;
  }

  @override
  Future<List<PrivacyConsentItem>> listConsents() async => consents;

  @override
  Future<PrivacyConsentItem> updateConsent(
    PrivacyConsentType type,
    bool granted,
  ) async {
    lastUpdatedConsentType = type;
    lastUpdatedConsentGranted = granted;
    final updated = PrivacyConsentItem(
      consentType: type,
      granted: granted,
      policyVersion: '2026.1',
      updatedAt: DateTime.utc(2026, 2, 1),
    );
    consents = consents
        .map((c) => c.consentType == type ? updated : c)
        .toList();
    return updated;
  }

  @override
  Future<void> deleteAccount() async {
    accountDeleted = true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 19 Profile & Settings Widgets', () {
    testWidgets('EditProfileScreen loads details and saves updated profile',
        (tester) async {
      final fakeProfileRepo = _FakeProfileRepository();
      final fakeAuthRepo = _FakeAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );
                    },
                    child: const Text('Open Edit'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Alex Morgan'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Jordan Rivera',
      );
      await tester.tap(find.widgetWithText(ActionChip, 'America/New_York'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Height (cm, opt.)'),
        '182',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Weight (kg, opt.)'),
        '76.4',
      );

      await tester.tap(find.widgetWithText(ElevatedButton, 'Save Profile'));
      await tester.pumpAndSettle();

      expect(fakeProfileRepo.lastProfileUpdate, isNotNull);
      expect(fakeProfileRepo.lastProfileUpdate!.fullName, 'Jordan Rivera');
      expect(fakeProfileRepo.lastProfileUpdate!.timezone, 'America/New_York');
      expect(fakeProfileRepo.lastProfileUpdate!.heightCm, 182);
      expect(fakeProfileRepo.lastProfileUpdate!.weightKg, 76.4);
    });

    testWidgets(
        'SettingsScreen updates theme mode, distance unit, and auto-sync toggle',
        (tester) async {
      final fakeProfileRepo = _FakeProfileRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final activeTheme = ref.watch(themeModeProvider);
              return MaterialApp(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: activeTheme,
                home: const SettingsScreen(),
              );
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Units & Synchronization'), findsOneWidget);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(fakeProfileRepo.lastSettingsUpdate?.themeMode, ThemeMode.dark);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      );
      expect(container.read(themeModeProvider), ThemeMode.dark);

      await tester.tap(find.text('Miles (mi)'));
      await tester.pumpAndSettle();
      expect(
        fakeProfileRepo.lastSettingsUpdate?.distanceUnit,
        AppDistanceUnit.mi,
      );

      await tester.tap(find.text('Auto-Sync Connected Wearables'));
      await tester.pumpAndSettle();
      expect(fakeProfileRepo.lastSettingsUpdate?.autoSyncEnabled, isFalse);
    });

    testWidgets(
        'PrivacySettingsScreen revokes AI consent and confirms account deletion',
        (tester) async {
      final fakeProfileRepo = _FakeProfileRepository();
      final fakeAuthRepo = _FakeAuthRepository();

      final router = GoRouter(
        initialLocation: AppRoutes.privacySettings,
        routes: [
          GoRoute(
            path: AppRoutes.privacySettings,
            builder: (_, __) => const PrivacySettingsScreen(),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (_, __) => const Scaffold(body: Text('Signed Out View')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            profileRepositoryProvider.overrideWithValue(fakeProfileRepo),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('AI Insights Processing'), findsOneWidget);

      // Required Terms switch cannot be toggled in-app (onChanged == null).
      final termsSwitch = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Terms of Service'),
      );
      expect(termsSwitch.onChanged, isNull);

      // Revoke optional AI Processing consent.
      await tester.tap(
        find.widgetWithText(SwitchListTile, 'AI Insights Processing'),
      );
      await tester.pumpAndSettle();

      expect(
        fakeProfileRepo.lastUpdatedConsentType,
        PrivacyConsentType.aiProcessing,
      );
      expect(fakeProfileRepo.lastUpdatedConsentGranted, isFalse);

      // Trigger two-step Delete Account confirmation.
      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete Account'));
      await tester.pumpAndSettle();

      expect(find.text('Delete WearSync Account?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Delete Account'));
      await tester.pumpAndSettle();

      expect(fakeProfileRepo.accountDeleted, isTrue);
      expect(fakeAuthRepo.loggedOut, isTrue);
      expect(find.text('Signed Out View'), findsOneWidget);
    });
  });
}
