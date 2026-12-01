import 'package:flutter/material.dart';

/// Semantic color tokens for WearSync Light and Dark Material 3 themes.
abstract final class AppColors {
  // Brand & Accent
  static const Color primary = Color(0xFF635BFF);
  static const Color primaryDark = Color(0xFF7A73FF);
  static const Color secondary = Color(0xFF0F766E);
  static const Color secondaryDark = Color(0xFF2DD4BF);
  static const Color accent = Color(0xFFF59E0B);
  static const Color accentDark = Color(0xFFFBBF24);

  // Light Mode Surfaces & Text
  static const Color backgroundLight = Color(0xFFF7F8FC);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE4E7F0);
  static const Color textPrimaryLight = Color(0xFF171923);
  static const Color textSecondaryLight = Color(0xFF5A5E72);

  // Dark Mode Surfaces & Text
  static const Color backgroundDark = Color(0xFF12131A);
  static const Color cardDark = Color(0xFF1C1D27);
  static const Color borderDark = Color(0xFF2B2D3C);
  static const Color textPrimaryDark = Color(0xFFF3F4F8);
  static const Color textSecondaryDark = Color(0xFF9CA1B8);

  // Semantic States
  static const Color successLight = Color(0xFF15803D);
  static const Color successDark = Color(0xFF4ADE80);
  static const Color errorLight = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFF87171);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);
}
