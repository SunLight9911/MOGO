import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/shadows/mogo_shadows.dart';
import '../buttons/mogo_pressable.dart';

/// White surface with the standard card radius and a hairline border.
class MogoCard extends StatelessWidget {
  const MogoCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = MogoRadius.card,
    this.color,
    this.onTap,
    this.elevated = false,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;
  final bool elevated;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final borderRadius = BorderRadius.circular(radius);
    final content = Padding(padding: padding, child: child);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? palette.card,
        borderRadius: borderRadius,
        border: Border.all(color: palette.border),
        boxShadow: elevated ? MogoShadows.cardOf(palette) : const <BoxShadow>[],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: onTap == null
            ? content
            : MogoPressable(
                onPressed: onTap,
                borderRadius: borderRadius,
                semanticLabel: semanticLabel,
                child: content,
              ),
      ),
    );
  }
}
