import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/feedback/mogo_empty_state.dart';
import '../../catalog/mogo_recipe.dart';
import '../../recipe/recipe_attribution.dart';

/// CC BY-SA credits for recipes MOGO translated and adapted.
class RecipeSourcesScreen extends StatelessWidget {
  const RecipeSourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final credited = <MogoRecipe>[
      for (final recipe in MogoStoreScope.of(context).recipes)
        if (recipe.source?.isCreativeCommons ?? false) recipe,
    ];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: MogoScreenScroll(
        bottom: 28,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Буцах',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              ),
              Expanded(
                child: Text(
                  mogoSourcesTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MogoTypography.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.text,
                  ),
                ),
              ),
            ],
          ),
        ),
        children: [
          Text(
            MogoCopy.sourcesIntro,
            style: MogoTypography.body.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: 12),
          if (credited.isEmpty)
            const MogoEmptyState(
              title: 'Лицензтэй жор алга',
              message: 'Нийтийн лицензтэй жор одоогоор алга.',
              icon: Icons.menu_book_outlined,
            )
          else
            for (final recipe in credited) ...[
              _Credit(recipe: recipe),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit({required this.recipe});

  final MogoRecipe recipe;

  @override
  Widget build(BuildContext context) {
    final source = recipe.source!;
    final author = source.author;
    final palette = MogoPalette.of(context);
    return MogoSoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(recipe.title, style: MogoTypography.label),
          const SizedBox(height: 2),
          Text(source.title, style: MogoTypography.body),
          if (author != null && author.isNotEmpty)
            Text('Зохиогч: $author', style: MogoTypography.caption),
          Text('Лиценз: ${source.licenseLabel}', style: MogoTypography.caption),
          MogoAttributionLink(label: MogoCopy.sourceLink, url: source.url),
          MogoAttributionLink(
            label: '${MogoCopy.licenseLink} · ${source.licenseLabel}',
            url: source.licenseUrl,
          ),
          Text(
            'орчуулж найруулсан',
            style: MogoTypography.caption.copyWith(color: palette.sage),
          ),
        ],
      ),
    );
  }
}
