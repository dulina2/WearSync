import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';

/// Destination resolved by the splash screen based on onboarding and auth state.
enum StartupDestination {
  onboarding,
  auth,
  home,
}

/// Abstract contract enabling deterministic unit and widget testing.
abstract interface class StartupRepository {
  Future<bool> hasSeenOnboarding();
  Future<void> markOnboardingSeen();
  Future<bool> hasValidSessionToken();
}

/// Default implementation backed by SharedPreferences and FlutterSecureStorage.
class LocalStartupRepository implements StartupRepository {
  LocalStartupRepository({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secureStorage;

  @override
  Future<bool> hasSeenOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(AppConstants.onboardingSeenKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markOnboardingSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.onboardingSeenKey, true);
    } catch (_) {
      // Non-fatal: user can still proceed past onboarding in this session.
    }
  }

  @override
  Future<bool> hasValidSessionToken() async {
    try {
      final token = await _secureStorage.read(key: AppConstants.accessTokenKey);
      return token != null && token.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
