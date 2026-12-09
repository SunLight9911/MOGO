import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_pressable.dart';

/// Mood choice with an icon. Emoji are not used as the icon.
class MogoMoodChip extends StatelessWidget {
  const MogoMoodChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    this.onSelected,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active = enabled && onSelected != null;
    final background = !active
        ? MogoColors.sand
        : selected
        ? MogoColors.coralSoft
        : MogoColors.white;
    final foreground = !active
        ? MogoColors.textMuted
        : selected
        ? MogoColors.coralDark
        : MogoColors.text;
    final borderColor = !active
        ? MogoColors.sand
        : selected
        ? MogoColors.coral
        : MogoColors.border;

    return MogoPressable(
      enabled: active,
      onPressed: active ? () => onSelected!(!selected) : null,
      selected: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      borderRadius: MogoRadius.pillAll,
      child: AnimatedContainer(
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 120,
        ),
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: MogoSpacing.space12,
          vertical: MogoSpacing.space8,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: MogoRadius.pillAll,
          border: Border.all(
            color: borderColor,
            width: selected && active ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: foreground),
            const SizedBox(width: MogoSpacing.space8),
            Text(
              label,
              style: MogoTypography.label.copyWith(color: foreground),
            ),
          ],
        ),
      ),
    );
  }
}
