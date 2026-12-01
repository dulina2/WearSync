import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Exception thrown when required mobile environment configuration is invalid.
class AppEnvException implements Exception {
  const AppEnvException(this.message);

  final String message;

  @override
  String toString() => 'AppEnvException: $message';
}

/// Validated runtime configuration for the WearSync Flutter client.
class AppEnv {
  const AppEnv({
    required this.appEnv,
    required this.apiBaseUrl,
    required this.enableDemoPreview,
  });

  final String appEnv;
  final Uri apiBaseUrl;
  final bool enableDemoPreview;

  static const String defaultDevUrl = 'http://10.0.2.2:4000/api';

  /// Loads `.env` (falling back to `.env.example` when `.env` is absent in dev)
  /// and validates required keys.
  static Future<AppEnv> load({String fileName = '.env'}) async {
    try {
      await dotenv.load(fileName: fileName);
    } catch (_) {
      // Fallback to template in local development if user has not copied .env yet
      try {
        await dotenv.load(fileName: '.env.example');
      } catch (e) {
        if (kDebugMode) {
          debugPrint('WearSync env load fallback failed: $e');
        }
      }
    }

    return fromMap(dotenv.env);
  }

  /// Pure validation constructor so unit tests can verify env parsing directly.
  static AppEnv fromMap(Map<String, String> values) {
    final envName = (values['APP_ENV'] ?? 'development').trim();
    final rawUrl = (values['API_BASE_URL'] ?? defaultDevUrl).trim();
    final parsedUri = Uri.tryParse(rawUrl);

    if (parsedUri == null ||
        !parsedUri.hasScheme ||
        (parsedUri.scheme != 'http' && parsedUri.scheme != 'https') ||
        parsedUri.host.isEmpty) {
      throw AppEnvException(
        'Invalid API_BASE_URL "$rawUrl". Expected an http or https URL with a valid host.',
      );
    }

    final demoRaw = (values['ENABLE_DEMO_PREVIEW'] ?? 'true').trim().toLowerCase();
    final enableDemo = demoRaw == 'true' || demoRaw == '1';

    return AppEnv(
      appEnv: envName.isEmpty ? 'development' : envName,
      apiBaseUrl: parsedUri,
      enableDemoPreview: enableDemo,
    );
  }
}
