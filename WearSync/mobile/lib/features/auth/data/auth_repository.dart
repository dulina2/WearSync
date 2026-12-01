import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_models.dart';
import 'token_storage.dart';

/// Authentication data repository contract.
abstract interface class AuthRepository {
  Future<AuthUser> login({
    required String email,
    required String password,
  });

  Future<AuthUser> register(RegisterRequest request);

  Future<void> logout();

  Future<String> requestPasswordReset({required String email});

  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });

  Future<bool> hasStoredSession();

  Future<AuthUser?> fetchCurrentUser();
}

/// REST API implementation targeting WearSync Express.js /api/auth endpoints.
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({
    required Dio dio,
    required TokenStorage tokenStorage,
  })  : _dio = dio,
        _tokenStorage = tokenStorage;

  final Dio _dio;
  final TokenStorage _tokenStorage;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email.trim().toLowerCase(),
          'password': password,
        },
      );
      final body = response.data ?? <String, dynamic>{};
      final tokens = AuthTokens.fromJson(
        (body['tokens'] as Map<String, dynamic>?) ?? body,
      );
      if (tokens.accessToken.isEmpty) {
        throw const AuthFailure('Server did not return a valid access token.');
      }
      await _tokenStorage.saveTokens(tokens);
      return AuthUser.fromJson(
        (body['user'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  @override
  Future<AuthUser> register(RegisterRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: request.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final tokens = AuthTokens.fromJson(
        (body['tokens'] as Map<String, dynamic>?) ?? body,
      );
      if (tokens.accessToken.isEmpty) {
        throw const AuthFailure('Registration succeeded without a session token.');
      }
      await _tokenStorage.saveTokens(tokens);
      return AuthUser.fromJson(
        (body['user'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      await _dio.post<void>(
        '/auth/logout',
        data: {if (refreshToken != null) 'refreshToken': refreshToken},
      );
    } on DioException {
      // Proceed with local token deletion even if server is unreachable.
    } finally {
      await _tokenStorage.clearTokens();
    }
  }

  @override
  Future<String> requestPasswordReset({required String email}) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/forgot-password',
        data: {'email': email.trim().toLowerCase()},
      );
      final body = response.data ?? <String, dynamic>{};
      return (body['message'] ??
              'If an account exists for that email, reset instructions were sent.')
          .toString();
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      await _dio.post<void>(
        '/auth/reset-password',
        data: {
          'token': token.trim(),
          'newPassword': newPassword,
        },
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }

  @override
  Future<bool> hasStoredSession() async {
    final accessToken = await _tokenStorage.readAccessToken();
    return accessToken != null && accessToken.trim().isNotEmpty;
  }

  @override
  Future<AuthUser?> fetchCurrentUser() async {
    final hasSession = await hasStoredSession();
    if (!hasSession) return null;
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/me');
      final body = response.data ?? <String, dynamic>{};
      return AuthUser.fromJson(
        (body['user'] as Map<String, dynamic>?) ?? <String, dynamic>{},
      );
    } on DioException catch (error) {
      throw mapDioException(error);
    }
  }
}
