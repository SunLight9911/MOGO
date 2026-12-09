import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';

/// Fixed-ratio image slot. Shows a calm surface when no image is supplied.
class MogoImageFrame extends StatelessWidget {
  const MogoImageFrame({
    super.key,
    this.image,
    this.aspectRatio = 4 / 3,
    this.borderRadius = MogoRadius.cardAll,
  });

  final Widget? image;
  final double aspectRatio;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child:
            image ??
            const ColoredBox(
              color: MogoColors.sand,
              child: ExcludeSemantics(
                child: Center(
                  child: Icon(
                    Icons.restaurant_rounded,
                    color: MogoColors.textMuted,
                    size: 28,
                  ),
                ),
              ),
            ),
      ),
    );
  }
}
