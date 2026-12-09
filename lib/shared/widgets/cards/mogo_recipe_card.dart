import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_icon_button.dart';
import '../chips/mogo_tag_chip.dart';
import 'mogo_card.dart';
import 'mogo_image_frame.dart';

/// Recipe surface: image, title, time, servings, and an optional favorite.
///
/// This is the visual foundation. It does not load recipes.
class MogoRecipeCard extends StatelessWidget {
  const MogoRecipeCard({
    super.key,
    required this.title,
    required this.timeLabel,
    required this.servingsLabel,
    this.costLabel,
    this.image,
    this.isFavorite = false,
    this.onTap,
    this.onFavoriteToggle,
  });

  final String title;
  final String timeLabel;
  final String servingsLabel;
  final String? costLabel;
  final Widget? image;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    return MogoCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              MogoImageFrame(image: image, borderRadius: BorderRadius.zero),
              Positioned(
                top: MogoSpacing.space8,
                right: MogoSpacing.space8,
                child: MogoIconButton(
                  icon: isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: isFavorite
                      ? MogoCopy.removeFavorite
                      : MogoCopy.addFavorite,
                  selected: isFavorite,
                  backgroundColor: isFavorite
                      ? MogoColors.pink
                      : MogoColors.white,
                  iconColor: isFavorite
                      ? MogoColors.coralDark
                      : MogoColors.text,
                  outlined: !isFavorite,
                  onPressed: onFavoriteToggle,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(MogoSpacing.card),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MogoTypography.h3,
                ),
                const SizedBox(height: MogoSpacing.space8),
                Wrap(
                  spacing: MogoSpacing.space8,
                  runSpacing: MogoSpacing.space8,
                  children: [
                    MogoTagChip(label: timeLabel, icon: Icons.schedule_rounded),
                    MogoTagChip(
                      label: servingsLabel,
                      icon: Icons.group_rounded,
                    ),
                    if (costLabel != null) MogoTagChip(label: costLabel!),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
