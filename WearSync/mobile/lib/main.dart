import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_env.dart';

/// Riverpod provider exposing the validated runtime environment.
final appEnvProvider = Provider<AppEnv>((ref) {
  throw UnimplementedError('appEnvProvider must be overridden in main()');
});

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final env = await AppEnv.load();
    runApp(
      ProviderScope(
        overrides: [
          appEnvProvider.overrideWithValue(env),
        ],
        child: const WearSyncApp(),
      ),
    );
  } on AppEnvException catch (error) {
    runApp(_StartupConfigErrorApp(message: error.message));
  } catch (error) {
    runApp(
      _StartupConfigErrorApp(
        message: 'Unexpected initialization failure: $error',
      ),
    );
  }
}

class _StartupConfigErrorApp extends StatelessWidget {
  const _StartupConfigErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF7F8FC),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Configuration Error\n\n$message',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFDC2626),
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
