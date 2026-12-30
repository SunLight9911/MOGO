import 'package:flutter/material.dart';

import 'mogo_colors.dart';

/// Brightness-aware surfaces, text, and borders.
///
/// Light values match [MogoColors]. Dark values use the night tokens so
/// cards, chips, and copy stay readable when the system is in dark mode.
@immutable
class MogoPalette extends ThemeExtension<MogoPalette> {
  const MogoPalette({
    required this.background,
    required this.surface,
    required this.card,
    required this.muted,
    required this.high,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.coral,
    required this.coralSoft,
    required this.sage,
    required this.mint,
    required this.oat,
    required this.sand,
    required this.error,
    required this.onAccent,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color card;
  final Color muted;
  final Color high;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color coral;
  final Color coralSoft;
  final Color sage;
  final Color mint;
  final Color oat;
  final Color sand;
  final Color error;
  final Color onAccent;
  final Color shadow;

  static const MogoPalette light = MogoPalette(
    background: MogoColors.cream,
    surface: MogoColors.white,
    card: MogoColors.white,
    muted: MogoColors.surfaceLow,
    high: MogoColors.surfaceHigh,
    text: MogoColors.text,
    textSecondary: MogoColors.textSecondary,
    textMuted: MogoColors.textMuted,
    border: MogoColors.border,
    coral: MogoColors.coral,
    coralSoft: MogoColors.coralSoft,
    sage: MogoColors.sageDark,
    mint: MogoColors.mint,
    oat: MogoColors.oat,
    sand: MogoColors.sand,
    error: MogoColors.error,
    onAccent: MogoColors.white,
    shadow: Color(0x14332C28),
  );

  static const MogoPalette dark = MogoPalette(
    background: MogoColors.night,
    surface: MogoColors.nightSurface,
    card: MogoColors.nightCard,
    muted: MogoColors.nightHigh,
    high: MogoColors.nightHigh,
    text: MogoColors.nightText,
    textSecondary: MogoColors.nightTextSecondary,
    textMuted: MogoColors.nightTextMuted,
    border: MogoColors.nightBorder,
    coral: MogoColors.nightCoral,
    coralSoft: MogoColors.nightCoralSoft,
    sage: MogoColors.nightSage,
    mint: MogoColors.nightMint,
    oat: MogoColors.nightOat,
    sand: MogoColors.nightSand,
    error: MogoColors.nightError,
    onAccent: MogoColors.night,
    shadow: Color(0x66000000),
  );

  static MogoPalette of(BuildContext context) {
    return Theme.of(context).extension<MogoPalette>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  MogoPalette copyWith({
    Color? background,
    Color? surface,
    Color? card,
    Color? muted,
    Color? high,
    Color? text,
    Color? textSecondary,
    Color? textMuted,
    Color? border,
    Color? coral,
    Color? coralSoft,
    Color? sage,
    Color? mint,
    Color? oat,
    Color? sand,
    Color? error,
    Color? onAccent,
    Color? shadow,
  }) {
    return MogoPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      card: card ?? this.card,
      muted: muted ?? this.muted,
      high: high ?? this.high,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      border: border ?? this.border,
      coral: coral ?? this.coral,
      coralSoft: coralSoft ?? this.coralSoft,
      sage: sage ?? this.sage,
      mint: mint ?? this.mint,
      oat: oat ?? this.oat,
      sand: sand ?? this.sand,
      error: error ?? this.error,
      onAccent: onAccent ?? this.onAccent,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  MogoPalette lerp(ThemeExtension<MogoPalette>? other, double t) {
    if (other is! MogoPalette) {
      return this;
    }
    return MogoPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      high: Color.lerp(high, other.high, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      oat: Color.lerp(oat, other.oat, t)!,
      sand: Color.lerp(sand, other.sand, t)!,
      error: Color.lerp(error, other.error, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}
