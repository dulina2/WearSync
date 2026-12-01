import 'dart:ui';
import 'package:flutter/material.dart';

/// Typography scale with tabular numeral support for telemetry and metrics.
abstract final class AppTypography {
  static TextTheme buildTextTheme({
    required Color primaryColor,
    required Color secondaryColor,
  }) {
    return TextTheme(
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.25,
        color: primaryColor,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.3,
        color: primaryColor,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: primaryColor,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: primaryColor,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: secondaryColor,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: secondaryColor,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: primaryColor,
      ),
    );
  }

  /// Style helper enforcing aligned tabular numerals for steps, BPM, and timestamps.
  static TextStyle metricStyle(
    BuildContext context, {
    double fontSize = 28,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
  }) {
    final baseColor = color ?? Theme.of(context).colorScheme.onSurface;
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: baseColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
