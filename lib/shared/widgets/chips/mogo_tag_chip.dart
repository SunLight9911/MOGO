import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';

/// Compact metadata such as time, servings, or a dietary note.
class MogoTagChip extends StatelessWidget {
  const MogoTagChip({super.key, required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: MogoColors.sand,
        borderRadius: MogoRadius.xsAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MogoSpacing.space8,
          vertical: MogoSpacing.space4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: MogoColors.textSecondary),
              const SizedBox(width: MogoSpacing.space4),
            ],
            Text(
              label,
              style: MogoTypography.label.copyWith(color: MogoColors.text),
            ),
          ],
        ),
      ),
    );
  }
}
