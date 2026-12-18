import 'package:flutter/material.dart';

import '../../core/theme/colors/mogo_colors.dart';
import '../../core/theme/typography/mogo_typography.dart';
import '../../shared/widgets/chrome/mogo_chrome.dart';
import '../catalog/mogo_recipe.dart';

/// Shown on a CC recipe: MOGO translated and adapted the source.
const String mogoAdaptedNote =
    'MOGO энэ жорыг монгол хэлээр орчуулж найруулсан.';

/// Shown on a recipe written for MOGO.
const String mogoOriginalLabel = 'MOGO жор';

/// Profile entry that lists CC BY-SA sources.
const String mogoSourcesTitle = 'Эх сурвалж ба лиценз';

/// Source line on a recipe. Demo fixtures have no [MogoRecipe.source].
class RecipeAttribution extends StatelessWidget {
  const RecipeAttribution({super.key, required this.source});

  final MogoRecipeSource? source;

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    if (source == null) {
      return const SizedBox.shrink();
    }
    if (source.isOriginal) {
      return const MogoSoftCard(
        child: Text(mogoOriginalLabel, style: MogoTypography.label),
      );
    }
    final author = source.author;
    return MogoSoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Эх сурвалж',
            style: MogoTypography.caption.copyWith(
              color: MogoColors.coral,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(source.title, style: MogoTypography.label),
          if (author != null && author.isNotEmpty)
            Text('Зохиогч: $author', style: MogoTypography.caption),
          Text('Лиценз: ${source.licenseLabel}', style: MogoTypography.caption),
          const SizedBox(height: 6),
          Text(
            mogoAdaptedNote,
            style: MogoTypography.caption.copyWith(
              color: MogoColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
