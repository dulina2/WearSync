import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wearsync/core/constants/app_constants.dart';
import 'package:wearsync/core/errors/app_failure.dart';
import 'package:wearsync/core/network/api_client.dart';
import 'package:wearsync/core/utils/form_validators.dart';
import 'package:wearsync/providers/connectivity_provider.dart';
import 'package:wearsync/providers/theme_provider.dart';

void main() {
  group('Core Error Mapping, Validators & Providers', () {
    test('mapDioException maps timeouts, 401/403, 400/422, and 5xx cleanly', () {
      final requestOptions = RequestOptions(path: '/activity/daily');

      final timeoutErr = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.connectionTimeout,
      );
      expect(mapDioException(timeoutErr), isA<NetworkFailure>());

      final authErr = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 401,
          data: {
            'error': {'message': 'Session expired'},
          },
        ),
      );
      final mappedAuth = mapDioException(authErr);
      expect(mappedAuth, isA<AuthFailure>());
      expect(mappedAuth.message, 'Session expired');

      final validationErr = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 422,
          data: {
            'error': {'message': 'Invalid step count'},
          },
        ),
      );
      final mappedValidation = mapDioException(validationErr);
      expect(mappedValidation, isA<ValidationFailure>());
      expect(mappedValidation.message, 'Invalid step count');

      final serverErr = DioException(
        requestOptions: requestOptions,
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: requestOptions,
          statusCode: 503,
        ),
      );
      expect(mapDioException(serverErr), isA<NetworkFailure>());
    });

    test('FormValidators validates full name, reset code, and whitespace', () {
      expect(FormValidators.validateFullName('   '), 'Full name is required');
      expect(FormValidators.validateFullName('A'), 'Enter at least 2 characters');
      expect(FormValidators.validateFullName('  Alex Morgan  '), isNull);
      expect(FormValidators.validateEmail('  alex@example.com  '), isNull);
      expect(FormValidators.validateResetCode('123'), isNotNull);
      expect(FormValidators.validateResetCode('reset-token-123'), isNull);
      expect(FormValidators.validateLoginPassword(''), isNotNull);
      expect(FormValidators.validateLoginPassword('secret'), isNull);
    });

    test('ThemeModeNotifier restores saved theme and persists updates', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.themeModeKey: 'dark',
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Trigger build and allow async _restoreSavedTheme() to complete.
      container.read(themeModeProvider);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(themeModeProvider), ThemeMode.dark);

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.light);
      expect(container.read(themeModeProvider), ThemeMode.light);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppConstants.themeModeKey), 'light');
    });

    test('connectivityStreamProvider falls back safely to online in test env',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final online = await container.read(connectivityStreamProvider.future);
      expect(online, isTrue);
    });
  });
}
