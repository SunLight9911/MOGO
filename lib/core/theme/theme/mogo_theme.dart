import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../colors/mogo_colors.dart';
import '../radius/mogo_radius.dart';
import '../typography/mogo_typography.dart';

/// Light MOGO theme. Dark mode is outside the current product scope.
abstract final class MogoTheme {
  static ThemeData get light {
    final textTheme = MogoTypography.textTheme;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: MogoColors.coral,
          brightness: Brightness.light,
          primary: MogoColors.coral,
          onPrimary: MogoColors.white,
          primaryContainer: MogoColors.coralSoft,
          onPrimaryContainer: MogoColors.coralDark,
          secondary: MogoColors.sageDark,
          onSecondary: MogoColors.white,
          secondaryContainer: MogoColors.mint,
          onSecondaryContainer: MogoColors.sageDark,
          tertiary: MogoColors.butter,
          onTertiary: MogoColors.text,
          tertiaryContainer: MogoColors.butterSoft,
          onTertiaryContainer: MogoColors.text,
          error: MogoColors.error,
          onError: MogoColors.white,
          surface: MogoColors.white,
          onSurface: MogoColors.text,
          onSurfaceVariant: MogoColors.textSecondary,
          outline: MogoColors.border,
          outlineVariant: MogoColors.border,
          surfaceTint: MogoColors.coral,
        ).copyWith(
          surfaceContainerLowest: MogoColors.white,
          surfaceContainerLow: MogoColors.cream,
          surfaceContainer: MogoColors.cream,
          surfaceContainerHigh: MogoColors.sand,
          surfaceContainerHighest: MogoColors.sand,
        );

    const border = OutlineInputBorder(
      borderRadius: MogoRadius.buttonAll,
      borderSide: BorderSide(color: MogoColors.border),
    );
    const focusedBorder = OutlineInputBorder(
      borderRadius: MogoRadius.buttonAll,
      borderSide: BorderSide(color: MogoColors.coral, width: 1.5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: MogoTypography.fontFamily,
      scaffoldBackgroundColor: MogoColors.cream,
      canvasColor: MogoColors.cream,
      colorScheme: colorScheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerColor: MogoColors.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: MogoColors.coralSoft,
      hoverColor: const Color(0x14F47C68),
      focusColor: MogoColors.coralSoft,
      appBarTheme: const AppBarTheme(
        backgroundColor: MogoColors.cream,
        foregroundColor: MogoColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: MogoTypography.h3,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: const CardThemeData(
        color: MogoColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: MogoRadius.cardAll,
          side: BorderSide(color: MogoColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: MogoColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: MogoColors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border,
        enabledBorder: border,
        focusedBorder: focusedBorder,
        floatingLabelBehavior: FloatingLabelBehavior.never,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: MogoRadius.buttonAll),
        contentTextStyle: MogoTypography.body.copyWith(color: MogoColors.cream),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: MogoColors.coral,
      ),
      iconTheme: const IconThemeData(color: MogoColors.text, size: 24),
    );
  }
}
