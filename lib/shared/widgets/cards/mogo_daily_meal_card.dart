import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_button.dart';
import 'mogo_card.dart';
import 'mogo_image_frame.dart';

/// Hero meal surface used later by the home recommendation.
///
/// Layout and actions only. It does not choose a meal.
class MogoDailyMealCard extends StatelessWidget {
  const MogoDailyMealCard({
    super.key,
    required this.title,
    required this.recommendation,
    required this.primaryActionLabel,
    this.meta,
    this.image,
    this.onPrimary,
    this.secondaryActionLabel,
    this.onSecondary,
  });

  final String title;
  final String recommendation;
  final String primaryActionLabel;
  final String? meta;
  final Widget? image;
  final VoidCallback? onPrimary;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return MogoCard(
      radius: MogoRadius.hero,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MogoImageFrame(
            image: image,
            aspectRatio: 16 / 10,
            borderRadius: BorderRadius.zero,
          ),
          Padding(
            padding: const EdgeInsets.all(MogoSpacing.space20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  recommendation,
                  style: MogoTypography.label.copyWith(
                    color: MogoColors.sageDark,
                  ),
                ),
                const SizedBox(height: MogoSpacing.space8),
                Text(title, style: MogoTypography.h2),
                if (meta != null) ...[
                  const SizedBox(height: MogoSpacing.space8),
                  Text(
                    meta!,
                    style: MogoTypography.body.copyWith(
                      color: MogoColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: MogoSpacing.space20),
                MogoPrimaryButton(
                  label: primaryActionLabel,
                  onPressed: onPrimary,
                  expanded: true,
                ),
                if (secondaryActionLabel != null) ...[
                  const SizedBox(height: MogoSpacing.space8),
                  MogoSecondaryButton(
                    label: secondaryActionLabel!,
                    onPressed: onSecondary,
                    expanded: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
