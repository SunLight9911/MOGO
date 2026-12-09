import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_pressable.dart';

/// Selectable filter. Selected state uses coral soft, not a coral fill.
class MogoFilterChip extends StatelessWidget {
  const MogoFilterChip({
    super.key,
    required this.label,
    required this.selected,
    this.onSelected,
    this.enabled = true,
  });

  final String label;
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
      child: _ChipSurface(
        background: background,
        borderColor: borderColor,
        borderWidth: selected && active ? 1.5 : 1,
        child: Text(
          label,
          style: MogoTypography.label.copyWith(color: foreground),
        ),
      ),
    );
  }
}

class _ChipSurface extends StatelessWidget {
  const _ChipSurface({
    required this.background,
    required this.borderColor,
    required this.borderWidth,
    required this.child,
  });

  final Color background;
  final Color borderColor;
  final double borderWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration: Duration(milliseconds: reduceMotion ? 0 : 120),
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(
        horizontal: MogoSpacing.space12,
        vertical: MogoSpacing.space8,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: MogoRadius.pillAll,
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}
