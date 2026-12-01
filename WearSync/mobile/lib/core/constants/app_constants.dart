/// Global application constants and provenance labels.
abstract final class AppConstants {
  static const String appName = 'WearSync';
  static const String appTagline = 'Smart Wearable Companion';

  static const String onboardingSeenKey = 'wearsync_onboarding_seen';
  static const String themeModeKey = 'wearsync_theme_mode';
  static const String accessTokenKey = 'wearsync_access_token';
  static const String refreshTokenKey = 'wearsync_refresh_token';
  static const String offlineSyncQueueKey = 'wearsync_offline_sync_queue_v1';

  static const String healthDisclaimer =
      'Informational only. WearSync does not diagnose medical conditions or recommend medication.';
}

/// Strict provenance tracking for every wearable, health, manual, or demo metric.
enum DataProvenance {
  bleGatt('Bluetooth LE'),
  healthConnect('Health Connect'),
  healthKit('Apple HealthKit'),
  manufacturerSdk('Manufacturer SDK'),
  manual('Manual Entry'),
  demo('Demo Data');

  const DataProvenance(this.displayLabel);
  final String displayLabel;
}
