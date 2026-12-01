import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return RemoteAuthRepository(
    dio: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});

/// Riverpod controller managing authentication state, session hydration,
/// login, registration, logout, and password reset.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState();
  }

  /// Hydrates the authenticated user from /api/users/me if tokens are stored.
  Future<bool> hydrateSession() async {
    final repo = ref.read(authRepositoryProvider);
    final hasSession = await repo.hasStoredSession();
    if (!hasSession) {
      state = const AuthState(isAuthenticated: false);
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await repo.fetchCurrentUser();
      if (user != null) {
        state = AuthState(
          user: user,
          isAuthenticated: true,
          isLoading: false,
        );
        return true;
      }
      state = const AuthState(isAuthenticated: false, isLoading: false);
      return false;
    } on AuthFailure {
      await repo.logout();
      state = const AuthState(isAuthenticated: false, isLoading: false);
      return false;
    } on AppFailure {
      // Offline / network error while a token exists: preserve offline session
      // flag so cached views remain accessible until connectivity returns.
      state = state.copyWith(isAuthenticated: true, isLoading: false);
      return true;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
          );
      state = AuthState(user: user, isAuthenticated: true, isLoading: false);
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorMessage: failure.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unexpected error while signing in.',
      );
      return false;
    }
  }

  Future<bool> register(RegisterRequest request) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await ref.read(authRepositoryProvider).register(request);
      state = AuthState(user: user, isAuthenticated: true, isLoading: false);
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorMessage: failure.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unexpected error while creating your account.',
      );
      return false;
    }
  }

  Future<String?> requestPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final message = await ref
          .read(authRepositoryProvider)
          .requestPasswordReset(email: email);
      state = state.copyWith(isLoading: false);
      return message;
    } on AppFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorMessage: failure.message);
      return null;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to request password reset.',
      );
      return null;
    }
  }

  Future<bool> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(authControllerProvider.notifier)._performReset(
            token: token,
            newPassword: newPassword,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(isLoading: false, errorMessage: failure.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to reset password.',
      );
      return false;
    }
  }

  Future<void> _performReset({
    required String token,
    required String newPassword,
  }) {
    return ref.read(authRepositoryProvider).resetPassword(
          token: token,
          newPassword: newPassword,
        );
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, clearError: true);
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState();
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
