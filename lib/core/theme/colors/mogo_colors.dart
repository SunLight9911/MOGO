import 'package:flutter/material.dart';

/// Semantic MOGO colors from the design system.
///
/// Feature widgets use these tokens, [MogoPalette], or [ThemeData]. They do
/// not declare their own hex values.
abstract final class MogoColors {
  static const Color coral = Color(0xFF9E412E);
  static const Color coralDark = Color(0xFF7F2B19);
  static const Color coralSoft = Color(0xFFFFDAD3);
  static const Color terracotta = Color(0xFFE77961);
  static const Color cream = Color(0xFFFCF9F2);
  static const Color white = Color(0xFFFFFFFF);
  static const Color sage = Color(0xFFBBCCAB);
  static const Color sageDark = Color(0xFF546348);
  static const Color mint = Color(0xFFD4E5C4);
  static const Color butter = Color(0xFFF6D879);
  static const Color butterSoft = Color(0xFFF9EBC6);
  static const Color pink = Color(0xFFEAC8D5);
  static const Color sand = Color(0xFFF0EEE7);
  static const Color surfaceLow = Color(0xFFF6F3EC);
  static const Color surfaceHigh = Color(0xFFEBE8E1);
  static const Color oat = Color(0xFFF2E0C5);
  static const Color text = Color(0xFF1C1C18);
  static const Color textSecondary = Color(0xFF56423E);
  static const Color textMuted = Color(0xFF695D47);
  static const Color border = Color(0xFFEAE5DC);
  static const Color error = Color(0xFFBA1A1A);
  static const Color success = Color(0xFF546348);
  static const Color warning = Color(0xFF9C7127);

  /// Warm night surfaces. Coral stays the action color.
  static const Color night = Color(0xFF1C1916);
  static const Color nightSurface = Color(0xFF26221E);
  static const Color nightCard = Color(0xFF2E2924);
  static const Color nightHigh = Color(0xFF3A342E);
  static const Color nightBorder = Color(0xFF4A433C);
  static const Color nightText = Color(0xFFF6F1E8);
  static const Color nightTextSecondary = Color(0xFFD4C8BC);
  static const Color nightTextMuted = Color(0xFFB5A89A);
  static const Color nightCoral = Color(0xFFE8A090);
  static const Color nightCoralSoft = Color(0xFF4A2E28);
  static const Color nightMint = Color(0xFF2F3D2C);
  static const Color nightSage = Color(0xFFC5D4B4);
  static const Color nightOat = Color(0xFF3F3428);
  static const Color nightSand = Color(0xFF332E29);
  static const Color nightError = Color(0xFFFFB4AB);
}
