import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/navigation/mogo_router.dart';
import '../../core/constants/mogo_copy.dart';
import '../../core/state/mogo_store.dart';
import '../../core/theme/colors/mogo_colors.dart';
import '../../core/theme/radius/mogo_radius.dart';
import '../../core/theme/typography/mogo_typography.dart';
import '../../shared/widgets/buttons/mogo_pressable.dart';
import '../../shared/widgets/chrome/mogo_chrome.dart';
import '../../shared/widgets/media/mogo_photo.dart';
import 'mogo_recipe.dart';

const String favoriteSaveFailedMessage =
    'Дуртайд хадгалж чадсангүй. Дахин оролдоно уу.';

/// Saves a favorite toggle and tells the cook when storage rejects it.
/// The store keeps the previous set when the save fails.
Future<void> saveFavoriteToggle(BuildContext context, String recipeId) async {
  try {
    await MogoStoreScope.read(context).toggleFavorite(recipeId);
  } catch (_) {
    if (context.mounted) {
      mogoToast(context, favoriteSaveFailedMessage);
    }
  }
}

class RecipeTile extends StatelessWidget {
  const RecipeTile({super.key, required this.recipe});

  final MogoRecipe recipe;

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
                        child: RecipeFavoriteButton(recipeId: recipe.id),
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
                        if (recipe.rating != null) ...[
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: MogoColors.terracotta,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            recipe.rating!.toStringAsFixed(1),
                            style: MogoTypography.caption,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            recipe.level,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: recipe.rating == null
                                ? TextAlign.start
                                : TextAlign.end,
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

/// Heart that toggles [MogoStore] and does not open the recipe.
class RecipeFavoriteButton extends StatelessWidget {
  const RecipeFavoriteButton({
    super.key,
    required this.recipeId,
    this.iconSize = 16,
    this.padding = 6,
    this.background,
  });

  final String recipeId;
  final double iconSize;
  final double padding;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final store = MogoStoreScope.of(context);
    final saved = store.isFavorite(recipeId);
    final label = saved ? MogoCopy.removeFavorite : MogoCopy.addFavorite;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: MogoPressable(
        semanticLabel: label,
        selected: saved,
        excludeChildSemantics: true,
        borderRadius: BorderRadius.circular(99),
        onPressed: () {
          unawaited(saveFavoriteToggle(context, recipeId));
        },
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: background ?? MogoColors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(padding),
                child: Icon(
                  saved
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: iconSize,
                  color: saved ? MogoColors.coral : MogoColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
