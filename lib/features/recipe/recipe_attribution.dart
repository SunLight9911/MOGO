import 'package:flutter/material.dart';

import '../../core/constants/mogo_copy.dart';
import '../../core/links/mogo_links.dart';
import '../../core/theme/colors/mogo_palette.dart';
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

/// Opens [url] and tells the cook when the system cannot.
Future<void> mogoOpenAttributionUrl(BuildContext context, String? url) async {
  final opened = await MogoLinks.openRaw(url);
  if (!opened && context.mounted) {
    mogoToast(context, MogoCopy.linkFailed);
  }
}

/// Tappable source or license address. Hidden when [url] is blank.
class MogoAttributionLink extends StatelessWidget {
  const MogoAttributionLink({
    super.key,
    required this.label,
    required this.url,
  });

  final String label;
  final String? url;

  @override
  Widget build(BuildContext context) {
    final address = url?.trim() ?? '';
    if (address.isEmpty) {
      return const SizedBox.shrink();
    }
    final palette = MogoPalette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: () => mogoOpenAttributionUrl(context, address),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          foregroundColor: palette.coral,
        ),
        child: Text(
          label,
          style: MogoTypography.label.copyWith(
            color: palette.coral,
            decoration: TextDecoration.underline,
            decorationColor: palette.coral,
          ),
        ),
      ),
    );
  }
}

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
    final palette = MogoPalette.of(context);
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
              color: palette.coral,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(source.title, style: MogoTypography.label),
          if (author != null && author.isNotEmpty)
            Text('Зохиогч: $author', style: MogoTypography.caption),
          Text('Лиценз: ${source.licenseLabel}', style: MogoTypography.caption),
          MogoAttributionLink(label: MogoCopy.sourceLink, url: source.url),
          MogoAttributionLink(
            label: '${MogoCopy.licenseLink} · ${source.licenseLabel}',
            url: source.licenseUrl,
          ),
          const SizedBox(height: 6),
          Text(
            mogoAdaptedNote,
            style: MogoTypography.caption.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
