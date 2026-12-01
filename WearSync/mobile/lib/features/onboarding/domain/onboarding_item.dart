import 'package:flutter/material.dart';

/// Immutable model representing a single onboarding slide.
class OnboardingItem {
  const OnboardingItem({
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.icon,
    required this.accentColor,
  });

  final String title;
  final String subtitle;
  final List<String> highlights;
  final IconData icon;
  final Color accentColor;
}

const List<OnboardingItem> wearSyncOnboardingItems = [
  OnboardingItem(
    title: 'Connect Compatible Wearables',
    subtitle:
        'Pair supported Bluetooth Low Energy wearables or link Health Connect and Apple HealthKit from one device hub.',
    highlights: [
      'Live connection & battery status where hardware supports it',
      'Clear compatibility labeling and troubleshooting steps',
    ],
    icon: Icons.watch_outlined,
    accentColor: Color(0xFF635BFF),
  ),
  OnboardingItem(
    title: 'Track Daily Activity & History',
    subtitle:
        'Monitor steps, distance, active minutes, and historical trends across daily, weekly, and monthly views.',
    highlights: [
      'Interactive dashboard summaries and personal goal progress',
      'Manual activity logging when offline or without a wearable',
    ],
    icon: Icons.insights_outlined,
    accentColor: Color(0xFF14B8A6),
  ),
  OnboardingItem(
    title: 'Transparent Sync & Provenance',
    subtitle:
        'Every metric shows where it came from—whether synced from a device, entered manually, or previewed in demo mode.',
    highlights: [
      'Explicit data-source labels and last synchronization time',
      'Demonstration data is never presented as real wearable telemetry',
    ],
    icon: Icons.sync_outlined,
    accentColor: Color(0xFFF59E0B),
  ),
  OnboardingItem(
    title: 'Privacy & Permissions First',
    subtitle:
        'You control which health permissions and notifications are enabled, and you can review or revoke consent anytime.',
    highlights: [
      'Encrypted token storage and scoped server-side AI insights',
      'Informational summaries only—never medical diagnoses',
    ],
    icon: Icons.verified_user_outlined,
    accentColor: Color(0xFF635BFF),
  ),
];
