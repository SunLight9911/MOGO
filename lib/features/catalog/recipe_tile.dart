import 'package:flutter/material.dart';

import '../../app/navigation/mogo_router.dart';
import '../../core/theme/colors/mogo_colors.dart';
import '../../core/theme/radius/mogo_radius.dart';
import '../../core/theme/typography/mogo_typography.dart';
import '../../shared/widgets/media/mogo_photo.dart';
import 'mogo_demo.dart';

class RecipeTile extends StatelessWidget {
  const RecipeTile({super.key, required this.recipe, this.favorite = false});

  final MogoRecipe recipe;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: MogoColors.white,
      borderRadius: MogoRadius.cardAll,
      child: InkWell(
        onTap: () =>
            MogoScope.of(context).open(MogoPlace.recipe, recipeId: recipe.id),
        borderRadius: MogoRadius.cardAll,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: MogoRadius.cardAll,
            border: Border.all(color: MogoColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MogoPhoto(url: recipe.image),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: MogoColors.white.withValues(
                            alpha: 0.9,
                          ),
                          child: Icon(
                            favorite || recipe.favorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 16,
                            color: favorite || recipe.favorite
                                ? MogoColors.coral
                                : MogoColors.textMuted,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: MogoColors.white.withValues(alpha: 0.92),
                            borderRadius: MogoRadius.smAll,
                          ),
                          child: Text(
                            '${recipe.minutes} мин',
                            style: MogoTypography.caption.copyWith(
                              color: MogoColors.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.cuisine.toUpperCase(),
                      style: MogoTypography.caption.copyWith(
                        color: MogoColors.coral,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      recipe.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: MogoTypography.label.copyWith(height: 1.25),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: MogoColors.terracotta,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          recipe.rating.toStringAsFixed(1),
                          style: MogoTypography.caption,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            recipe.level,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: MogoTypography.caption.copyWith(
                              color: MogoColors.sageDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
