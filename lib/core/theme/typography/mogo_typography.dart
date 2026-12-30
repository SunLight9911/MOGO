import 'package:flutter/material.dart';

/// Nunito Sans text styles.
///
/// The bundled font includes Mongolian Cyrillic, including Ө/ө and Ү/ү.
/// Color is omitted so [ThemeData] and [DefaultTextStyle] can follow
/// light and dark palettes.
abstract final class MogoTypography {
  static const String fontFamily = 'Nunito Sans';

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    height: 1.15,
  );

  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    height: 1.2,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.45,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static TextTheme textThemeFor(Color text, Color secondary) {
    return TextTheme(
      displayLarge: display.copyWith(color: text),
      headlineLarge: h1.copyWith(color: text),
      headlineMedium: h2.copyWith(color: text),
      titleLarge: h3.copyWith(color: text),
      bodyLarge: bodyLarge.copyWith(color: text),
      bodyMedium: body.copyWith(color: text),
      bodySmall: caption.copyWith(color: secondary),
      labelLarge: button.copyWith(color: text),
      labelMedium: label.copyWith(color: text),
    );
  }

  static TextTheme get textTheme {
    return textThemeFor(const Color(0xFF1C1C18), const Color(0xFF56423E));
  }
}
