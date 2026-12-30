import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_palette.dart';
import 'mogo_pressable.dart';

/// Icon action with a 48 dp target and a required spoken label.
class MogoIconButton extends StatelessWidget {
  const MogoIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.selected = false,
    this.size = 48,
    this.backgroundColor,
    this.iconColor,
    this.outlined = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool selected;
  final double size;
  final Color? backgroundColor;
  final Color? iconColor;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final palette = MogoPalette.of(context);
    final resolvedBackground =
        backgroundColor ?? (selected ? palette.coralSoft : null);
    final resolvedIcon = iconColor ?? (selected ? palette.coral : palette.text);
    final radius = BorderRadius.circular(size / 2);

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: MogoPressable(
        onPressed: onPressed,
        enabled: enabled,
        selected: selected,
        semanticLabel: label,
        excludeChildSemantics: true,
        borderRadius: radius,
        child: SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: resolvedBackground,
              shape: BoxShape.circle,
              border: outlined ? Border.all(color: palette.border) : null,
            ),
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: resolvedIcon,
                      ),
                    )
                  : Icon(icon, size: 22, color: resolvedIcon),
            ),
          ),
        ),
      ),
    );
  }
}
