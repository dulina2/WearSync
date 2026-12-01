import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/profile_models.dart';

abstract interface class ProfileRepository {
  Future<UserProfileDetails> fetchProfile();
  Future<UserProfileDetails> updateProfile(UpdateProfileInput input);
  Future<UserSettingsData> fetchSettings();
  Future<UserSettingsData> updateSettings(UserSettingsData settings);
  Future<List<PrivacyConsentItem>> listConsents();
  Future<PrivacyConsentItem> updateConsent(
    PrivacyConsentType type,
    bool granted,
  );
  Future<void> deleteAccount();
}

class RemoteProfileRepository implements ProfileRepository {
  RemoteProfileRepository(this._dio);

  final Dio _dio;

  @override
  Future<UserProfileDetails> fetchProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/me');
      final body = response.data ?? <String, dynamic>{};
      final raw = body['user'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('User profile missing from response.');
      }
      return UserProfileDetails.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to fetch profile.');
    }
  }

  @override
  Future<UserProfileDetails> updateProfile(UpdateProfileInput input) async {
    try {
      await _dio.put<Map<String, dynamic>>('/users/me', data: input.toJson());
      return fetchProfile();
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to update profile.');
    }
  }

  @override
  Future<UserSettingsData> fetchSettings() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/settings');
      final body = response.data ?? <String, dynamic>{};
      final raw =
          body['settings'] as Map<String, dynamic>? ?? <String, dynamic>{};
      return UserSettingsData.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load settings.');
    }
  }

  @override
  Future<UserSettingsData> updateSettings(UserSettingsData settings) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/users/settings',
        data: settings.toJson(),
      );
      final body = response.data ?? <String, dynamic>{};
      final raw =
          body['settings'] as Map<String, dynamic>? ?? <String, dynamic>{};
      return UserSettingsData.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to update settings.');
    }
  }

  @override
  Future<List<PrivacyConsentItem>> listConsents() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/consents');
      final body = response.data ?? <String, dynamic>{};
      final raw = body['consents'] as List<dynamic>? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PrivacyConsentItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to load privacy consents.');
    }
  }

  @override
  Future<PrivacyConsentItem> updateConsent(
    PrivacyConsentType type,
    bool granted,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/users/consents',
        data: {
          'consentType': type.apiValue,
          'granted': granted,
          'policyVersion': '2026.1',
        },
      );
      final body = response.data ?? <String, dynamic>{};
      final raw = body['consent'] as Map<String, dynamic>?;
      if (raw == null) {
        throw const NetworkFailure('Updated consent missing from response.');
      }
      return PrivacyConsentItem.fromJson(raw);
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw const UnknownFailure('Failed to update privacy consent.');
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _dio.delete<Map<String, dynamic>>('/users/me');
    } on DioException catch (e) {
      throw mapDioException(e);
    } catch (_) {
      throw const UnknownFailure('Failed to delete account.');
    }
  }
}
