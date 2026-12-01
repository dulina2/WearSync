import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/token_storage.dart';
import '../../features/auth/domain/auth_models.dart';
import '../../main.dart';
import '../errors/app_failure.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

/// Shared Dio HTTP client configured with Bearer token injection and
/// automatic single-flight 401 refresh-token rotation.
final apiClientProvider = Provider<Dio>((ref) {
  final env = ref.watch(appEnvProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  final options = BaseOptions(
    baseUrl: env.apiBaseUrl.toString(),
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 15),
    headers: const {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  );

  final dio = Dio(options);
  final refreshDio = Dio(options);
  Completer<String?>? refreshCompleter;

  Future<String?> refreshAccessToken() async {
    if (refreshCompleter != null) {
      return refreshCompleter!.future;
    }

    refreshCompleter = Completer<String?>();
    try {
      final storedRefresh = await tokenStorage.readRefreshToken();
      if (storedRefresh == null || storedRefresh.isEmpty) {
        refreshCompleter!.complete(null);
        return null;
      }

      final response = await refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': storedRefresh},
      );
      final body = response.data ?? <String, dynamic>{};
      final tokens = AuthTokens.fromJson(
        (body['tokens'] as Map<String, dynamic>?) ?? body,
      );

      if (tokens.accessToken.isEmpty || tokens.refreshToken.isEmpty) {
        await tokenStorage.clearTokens();
        refreshCompleter!.complete(null);
        return null;
      }

      await tokenStorage.saveTokens(tokens);
      refreshCompleter!.complete(tokens.accessToken);
      return tokens.accessToken;
    } catch (_) {
      await tokenStorage.clearTokens();
      refreshCompleter!.complete(null);
      return null;
    } finally {
      refreshCompleter = null;
    }
  }

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (reqOptions, handler) async {
        final token = await tokenStorage.readAccessToken();
        if (token != null && token.isNotEmpty) {
          reqOptions.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(reqOptions);
      },
      onError: (err, handler) async {
        final status = err.response?.statusCode;
        final path = err.requestOptions.path;
        final alreadyRetried = err.requestOptions.extra['_retried'] == true;

        final isAuthEndpoint = path.contains('/auth/login') ||
            path.contains('/auth/register') ||
            path.contains('/auth/refresh');

        if (status == 401 && !alreadyRetried && !isAuthEndpoint) {
          final newAccessToken = await refreshAccessToken();
          if (newAccessToken != null) {
            final retryOptions = err.requestOptions;
            retryOptions.extra['_retried'] = true;
            retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';

            try {
              final retryResponse = await dio.fetch<dynamic>(retryOptions);
              handler.resolve(retryResponse);
              return;
            } on DioException catch (retryErr) {
              handler.next(retryErr);
              return;
            }
          }
        }

        handler.next(err);
      },
    ),
  );

  return dio;
});

/// Maps Dio exceptions and backend `{ error: { message } }` envelopes into AppFailure.
AppFailure mapDioException(DioException error) {
  if (error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.connectionError) {
    return const NetworkFailure(
      'Unable to reach the WearSync API server. Check your network or backend status.',
    );
  }

  final statusCode = error.response?.statusCode;
  final data = error.response?.data;
  String? serverMessage;
  if (data is Map<String, dynamic>) {
    final nestedError = data['error'];
    if (nestedError is Map<String, dynamic>) {
      serverMessage = nestedError['message']?.toString();
    } else {
      serverMessage = data['message']?.toString() ?? nestedError?.toString();
    }
  }

  if (statusCode == 401 || statusCode == 403) {
    return AuthFailure(
      serverMessage ?? 'Authentication failed. Verify your credentials.',
      code: statusCode?.toString(),
    );
  }

  if (statusCode == 400 || statusCode == 409 || statusCode == 422) {
    return ValidationFailure(
      serverMessage ?? 'Please review the submitted fields and try again.',
      code: statusCode?.toString(),
    );
  }

  return NetworkFailure(
    serverMessage ?? 'Request failed (${statusCode ?? 'unknown error'}).',
    code: statusCode?.toString(),
  );
}
