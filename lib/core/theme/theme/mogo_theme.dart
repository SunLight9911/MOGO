import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../colors/mogo_colors.dart';
import '../colors/mogo_palette.dart';
import '../radius/mogo_radius.dart';
import '../typography/mogo_typography.dart';

/// Light and dark MOGO themes. Widgets read [MogoPalette] for surfaces.
abstract final class MogoTheme {
  static ThemeData get light => _build(MogoPalette.light, Brightness.light);

  static ThemeData get dark => _build(MogoPalette.dark, Brightness.dark);

  static ThemeData _build(MogoPalette palette, Brightness brightness) {
    final textTheme = MogoTypography.textThemeFor(
      palette.text,
      palette.textSecondary,
    );
    final isDark = brightness == Brightness.dark;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: MogoColors.coral,
          brightness: brightness,
          primary: isDark ? MogoColors.terracotta : MogoColors.coral,
          onPrimary: isDark ? MogoColors.night : MogoColors.white,
          primaryContainer: palette.coralSoft,
          onPrimaryContainer: isDark ? palette.coral : MogoColors.coralDark,
          secondary: palette.sage,
          onSecondary: isDark ? MogoColors.night : MogoColors.white,
          secondaryContainer: palette.mint,
          onSecondaryContainer: palette.sage,
          tertiary: MogoColors.butter,
          onTertiary: palette.text,
          tertiaryContainer: isDark ? palette.oat : MogoColors.butterSoft,
          onTertiaryContainer: palette.text,
          error: palette.error,
          onError: isDark ? MogoColors.night : MogoColors.white,
          surface: palette.surface,
          onSurface: palette.text,
          onSurfaceVariant: palette.textSecondary,
          outline: palette.border,
          outlineVariant: palette.border,
          surfaceTint: palette.coral,
        ).copyWith(
          surfaceContainerLowest: palette.surface,
          surfaceContainerLow: palette.background,
          surfaceContainer: palette.muted,
          surfaceContainerHigh: palette.high,
          surfaceContainerHighest: palette.high,
        );

    final border = OutlineInputBorder(
      borderRadius: MogoRadius.buttonAll,
      borderSide: BorderSide(color: palette.border),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: MogoRadius.buttonAll,
      borderSide: BorderSide(color: palette.coral, width: 1.5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: MogoTypography.fontFamily,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      colorScheme: colorScheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerColor: palette.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: palette.coralSoft,
      hoverColor: palette.coral.withValues(alpha: 0.08),
      focusColor: palette.coralSoft,
      extensions: <ThemeExtension<dynamic>>[palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: MogoTypography.h3.copyWith(color: palette.text),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: MogoRadius.cardAll,
          side: BorderSide(color: palette.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: focusedBorder,
        floatingLabelBehavior: FloatingLabelBehavior.never,
        hintStyle: MogoTypography.body.copyWith(color: palette.textMuted),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: isDark ? palette.high : MogoColors.text,
        shape: const RoundedRectangleBorder(borderRadius: MogoRadius.buttonAll),
        contentTextStyle: MogoTypography.body.copyWith(
          color: isDark ? palette.text : MogoColors.cream,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: palette.coral),
      iconTheme: IconThemeData(color: palette.text, size: 24),
      chipTheme: ChipThemeData(
        backgroundColor: palette.high,
        selectedColor: palette.coralSoft,
        disabledColor: palette.sand,
        labelStyle: MogoTypography.caption.copyWith(
          color: palette.text,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: MogoTypography.caption.copyWith(
          color: palette.coral,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: const StadiumBorder(),
        side: BorderSide.none,
        showCheckmark: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: isDark ? MogoColors.terracotta : MogoColors.coral,
          foregroundColor: isDark ? MogoColors.night : MogoColors.white,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: palette.coral,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }
}
