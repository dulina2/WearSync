import 'package:flutter/material.dart';

enum AppDistanceUnit {
  km('KM', 'Kilometers (km)'),
  mi('MI', 'Miles (mi)');

  const AppDistanceUnit(this.apiValue, this.displayLabel);
  final String apiValue;
  final String displayLabel;

  static AppDistanceUnit fromApi(String raw) {
    return raw.toUpperCase() == 'MI'
        ? AppDistanceUnit.mi
        : AppDistanceUnit.km;
  }
}

enum PrivacyConsentType {
  terms('TERMS', 'Terms of Service', 'Core WearSync account terms.', false),
  privacy(
    'PRIVACY',
    'Privacy Notice',
    'Essential privacy policy for account security.',
    false,
  ),
  healthData(
    'HEALTH_DATA',
    'Health & Activity Storage',
    'Store synced steps, workouts, heart-rate, and sleep logs.',
    true,
  ),
  aiProcessing(
    'AI_PROCESSING',
    'AI Insights Processing',
    'Allow server-side Gemini summaries and Q&A over your records.',
    true,
  ),
  bluetooth(
    'BLUETOOTH',
    'Bluetooth LE Scanning',
    'Allow BLE discovery and GATT profile synchronization.',
    true,
  );

  const PrivacyConsentType(
    this.apiValue,
    this.title,
    this.description,
    this.canRevokeInApp,
  );

  final String apiValue;
  final String title;
  final String description;
  final bool canRevokeInApp;

  static PrivacyConsentType fromApi(String raw) {
    return switch (raw.toUpperCase()) {
      'TERMS' => PrivacyConsentType.terms,
      'PRIVACY' => PrivacyConsentType.privacy,
      'AI_PROCESSING' => PrivacyConsentType.aiProcessing,
      'BLUETOOTH' => PrivacyConsentType.bluetooth,
      _ => PrivacyConsentType.healthData,
    };
  }
}

class UserProfileDetails {
  const UserProfileDetails({
    required this.id,
    required this.email,
    required this.fullName,
    required this.timezone,
    this.heightCm,
    this.weightKg,
  });

  final String id;
  final String email;
  final String fullName;
  final String timezone;
  final double? heightCm;
  final double? weightKg;

  factory UserProfileDetails.fromJson(Map<String, dynamic> json) {
    return UserProfileDetails(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['fullName'] ?? '').toString(),
      timezone: (json['timezone'] ?? 'UTC').toString(),
      heightCm: (json['heightCm'] as num?)?.toDouble(),
      weightKg: (json['weightKg'] as num?)?.toDouble(),
    );
  }
}

class UpdateProfileInput {
  const UpdateProfileInput({
    required this.fullName,
    required this.timezone,
    this.heightCm,
    this.weightKg,
  });

  final String fullName;
  final String timezone;
  final double? heightCm;
  final double? weightKg;

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'timezone': timezone,
        'heightCm': heightCm,
        'weightKg': weightKg,
      };
}

class UserSettingsData {
  const UserSettingsData({
    this.themeMode = ThemeMode.system,
    this.locale = 'en',
    this.distanceUnit = AppDistanceUnit.km,
    this.autoSyncEnabled = true,
  });

  final ThemeMode themeMode;
  final String locale;
  final AppDistanceUnit distanceUnit;
  final bool autoSyncEnabled;

  UserSettingsData copyWith({
    ThemeMode? themeMode,
    String? locale,
    AppDistanceUnit? distanceUnit,
    bool? autoSyncEnabled,
  }) {
    return UserSettingsData(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      distanceUnit: distanceUnit ?? this.distanceUnit,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
    );
  }

  static ThemeMode _parseThemeMode(String raw) {
    return switch (raw.toUpperCase()) {
      'LIGHT' => ThemeMode.light,
      'DARK' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  String get themeApiValue => switch (themeMode) {
        ThemeMode.light => 'LIGHT',
        ThemeMode.dark => 'DARK',
        ThemeMode.system => 'SYSTEM',
      };

  factory UserSettingsData.fromJson(Map<String, dynamic> json) {
    return UserSettingsData(
      themeMode: _parseThemeMode((json['themeMode'] ?? 'SYSTEM').toString()),
      locale: (json['locale'] ?? 'en').toString(),
      distanceUnit:
          AppDistanceUnit.fromApi((json['distanceUnit'] ?? 'KM').toString()),
      autoSyncEnabled: (json['autoSyncEnabled'] ?? true) as bool,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeApiValue,
        'locale': locale,
        'distanceUnit': distanceUnit.apiValue,
        'autoSyncEnabled': autoSyncEnabled,
      };
}

class PrivacyConsentItem {
  const PrivacyConsentItem({
    required this.consentType,
    required this.granted,
    required this.policyVersion,
    required this.updatedAt,
  });

  final PrivacyConsentType consentType;
  final bool granted;
  final String policyVersion;
  final DateTime updatedAt;

  PrivacyConsentItem copyWith({bool? granted}) {
    return PrivacyConsentItem(
      consentType: consentType,
      granted: granted ?? this.granted,
      policyVersion: policyVersion,
      updatedAt: updatedAt,
    );
  }

  factory PrivacyConsentItem.fromJson(Map<String, dynamic> json) {
    return PrivacyConsentItem(
      consentType: PrivacyConsentType.fromApi(
        (json['consentType'] ?? 'HEALTH_DATA').toString(),
      ),
      granted: (json['granted'] ?? false) as bool,
      policyVersion: (json['policyVersion'] ?? '2026.1').toString(),
      updatedAt: DateTime.tryParse((json['updatedAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}
