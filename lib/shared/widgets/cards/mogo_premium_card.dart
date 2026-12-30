import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_button.dart';
import 'mogo_card.dart';

/// Quiet premium summary. Pricing and purchase stay out of this phase.
class MogoPremiumCard extends StatelessWidget {
  const MogoPremiumCard({
    super.key,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return MogoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: MogoColors.butterSoft,
              borderRadius: MogoRadius.pillAll,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MogoSpacing.space12,
                vertical: MogoSpacing.space4,
              ),
              child: Text(
                MogoCopy.premiumBadge,
                style: MogoTypography.label.copyWith(color: MogoColors.text),
              ),
            ),
          ),
          const SizedBox(height: MogoSpacing.space12),
          Text(title, style: MogoTypography.h3),
          const SizedBox(height: MogoSpacing.space8),
          Text(
            description,
            style: MogoTypography.body.copyWith(color: palette.textSecondary),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: MogoSpacing.space16),
            MogoSecondaryButton(
              label: actionLabel!,
              onPressed: onAction,
              expanded: true,
            ),
          ],
        ],
      ),
    );
  }
}
