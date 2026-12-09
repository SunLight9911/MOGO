import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';

enum MogoSnackbarKind { info, success, error }

/// Short confirmation that does not depend on color alone.
abstract final class MogoSnackbar {
  static const Duration duration = Duration(seconds: 3);

  static void show(
    BuildContext context, {
    required String message,
    MogoSnackbarKind kind = MogoSnackbarKind.info,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          backgroundColor: _background(kind),
          shape: const RoundedRectangleBorder(
            borderRadius: MogoRadius.buttonAll,
          ),
          content: Row(
            children: [
              Icon(_icon(kind), color: MogoColors.cream, size: 20),
              const SizedBox(width: MogoSpacing.space12),
              Expanded(
                child: Text(
                  message,
                  style: MogoTypography.body.copyWith(color: MogoColors.cream),
                ),
              ),
            ],
          ),
        ),
      );
  }

  static Color _background(MogoSnackbarKind kind) {
    return switch (kind) {
      MogoSnackbarKind.success => MogoColors.sageDark,
      MogoSnackbarKind.error => MogoColors.error,
      MogoSnackbarKind.info => MogoColors.text,
    };
  }

  static IconData _icon(MogoSnackbarKind kind) {
    return switch (kind) {
      MogoSnackbarKind.success => Icons.check_circle_rounded,
      MogoSnackbarKind.error => Icons.error_outline_rounded,
      MogoSnackbarKind.info => Icons.info_rounded,
    };
  }
}
