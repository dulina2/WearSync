import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/auth_models.dart';

/// Contract for encrypted credential token persistence.
abstract interface class TokenStorage {
  Future<void> saveTokens(AuthTokens tokens);
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> clearTokens();
}

/// Hardware-backed secure storage implementation using FlutterSecureStorage.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveTokens(AuthTokens tokens) async {
    await _storage.write(
      key: AppConstants.accessTokenKey,
      value: tokens.accessToken,
    );
    await _storage.write(
      key: AppConstants.refreshTokenKey,
      value: tokens.refreshToken,
    );
  }

  @override
  Future<String?> readAccessToken() {
    return _storage.read(key: AppConstants.accessTokenKey);
  }

  @override
  Future<String?> readRefreshToken() {
    return _storage.read(key: AppConstants.refreshTokenKey);
  }

  @override
  Future<void> clearTokens() async {
    await _storage.delete(key: AppConstants.accessTokenKey);
    await _storage.delete(key: AppConstants.refreshTokenKey);
  }
}
