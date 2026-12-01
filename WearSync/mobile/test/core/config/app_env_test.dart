import 'package:flutter_test/flutter_test.dart';
import 'package:wearsync/core/config/app_env.dart';

void main() {
  group('AppEnv.fromMap', () {
    test('parses valid development configuration', () {
      final env = AppEnv.fromMap({
        'APP_ENV': 'development',
        'API_BASE_URL': 'http://10.0.2.2:4000/api',
        'ENABLE_DEMO_PREVIEW': 'true',
      });

      expect(env.appEnv, 'development');
      expect(env.apiBaseUrl.toString(), 'http://10.0.2.2:4000/api');
      expect(env.enableDemoPreview, isTrue);
    });

    test('uses safe defaults when keys are omitted', () {
      final env = AppEnv.fromMap({});

      expect(env.appEnv, 'development');
      expect(env.apiBaseUrl.toString(), AppEnv.defaultDevUrl);
      expect(env.enableDemoPreview, isTrue);
    });

    test('throws AppEnvException on invalid API_BASE_URL', () {
      expect(
        () => AppEnv.fromMap({'API_BASE_URL': 'not-a-valid-url'}),
        throwsA(isA<AppEnvException>()),
      );
    });

    test('throws AppEnvException on non-http scheme', () {
      expect(
        () => AppEnv.fromMap({'API_BASE_URL': 'ftp://example.com/api'}),
        throwsA(isA<AppEnvException>()),
      );
    });
  });
}
