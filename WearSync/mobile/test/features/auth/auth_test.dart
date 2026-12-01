import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/errors/app_failure.dart';
import 'package:wearsync/core/theme/app_theme.dart';
import 'package:wearsync/core/utils/form_validators.dart';
import 'package:wearsync/features/auth/data/auth_repository.dart';
import 'package:wearsync/features/auth/domain/auth_models.dart';
import 'package:wearsync/features/auth/presentation/auth_controller.dart';
import 'package:wearsync/features/auth/presentation/forgot_password_screen.dart';
import 'package:wearsync/features/auth/presentation/login_screen.dart';
import 'package:wearsync/features/auth/presentation/register_screen.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.storedSession = false,
    this.fetchUserError,
  });

  final bool storedSession;
  final Object? fetchUserError;
  bool logoutCalled = false;

  @override
  Future<bool> hasStoredSession() async => storedSession;

  @override
  Future<AuthUser?> fetchCurrentUser() async {
    if (fetchUserError != null) throw fetchUserError!;
    return null;
  }

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    return AuthUser(id: 'u1', email: email, fullName: 'Alex Morgan');
  }

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }

  @override
  Future<AuthUser> register(RegisterRequest request) async {
    return AuthUser(
      id: 'u1',
      email: request.email,
      fullName: request.fullName,
    );
  }

  @override
  Future<String> requestPasswordReset({required String email}) async {
    return 'Reset code sent.';
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {}
}

void main() {
  group('FormValidators', () {
    test('rejects invalid email and weak password', () {
      expect(FormValidators.validateEmail('bad-email'), isNotNull);
      expect(FormValidators.validatePassword('short'), isNotNull);
      expect(FormValidators.validatePassword('lowercase1'), isNotNull);
    });

    test('accepts strong password and matching confirmation', () {
      expect(FormValidators.validateEmail('alex@example.com'), isNull);
      expect(FormValidators.validatePassword('WearSync1'), isNull);
      expect(
        FormValidators.validateConfirmPassword('WearSync1', 'WearSync1'),
        isNull,
      );
      expect(
        FormValidators.validateConfirmPassword('Other123', 'WearSync1'),
        isNotNull,
      );
    });
  });

  group('Auth Screens', () {
    testWidgets('LoginScreen shows validation errors on empty submit',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const LoginScreen(),
          ),
        ),
      );

      await tester.tap(find.text('Sign In'));
      await tester.pump();

      expect(find.text('Email address is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets('RegisterScreen requires privacy consent before submit',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterScreen(),
          ),
        ),
      );

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pump();

      expect(
        find.text('Privacy consent is required to create an account.'),
        findsOneWidget,
      );
    });

    testWidgets('ForgotPasswordScreen transitions to reset token entry',
        (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ForgotPasswordScreen(),
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField).first,
        '  alex@example.com ',
      );
      await tester.tap(find.text('Send Reset Instructions'));
      await tester.pumpAndSettle();

      expect(find.text('Enter Reset Token'), findsOneWidget);
      expect(find.text('Reset code sent.'), findsOneWidget);
    });
  });

  group('AuthController Session Hydration', () {
    test('preserves offline authenticated session on NetworkFailure', () async {
      final repo = _FakeAuthRepository(
        storedSession: true,
        fetchUserError: const NetworkFailure('Offline'),
      );
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final hydrated =
          await container.read(authControllerProvider.notifier).hydrateSession();
      expect(hydrated, isTrue);
      expect(container.read(authControllerProvider).isAuthenticated, isTrue);
      expect(repo.logoutCalled, isFalse);
    });

    test('clears stored session when fetchCurrentUser throws AuthFailure',
        () async {
      final repo = _FakeAuthRepository(
        storedSession: true,
        fetchUserError: const AuthFailure('Expired token'),
      );
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final hydrated =
          await container.read(authControllerProvider.notifier).hydrateSession();
      expect(hydrated, isFalse);
      expect(container.read(authControllerProvider).isAuthenticated, isFalse);
      expect(repo.logoutCalled, isTrue);
    });
  });
}
