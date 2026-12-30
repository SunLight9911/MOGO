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

/// Caption prefix under a credited recipe photo.
const String mogoPhotoCreditPrefix = 'Зураг: ';

/// Sources-screen heading for recipe photo credits.
const String mogoPhotoSourcesTitle = 'Зургийн эх сурвалж';

/// Calm empty copy when no recipe has a photo credit.
const String mogoPhotoSourcesEmptyTitle = 'Зургийн эх сурвалж алга';
const String mogoPhotoSourcesEmptyMessage =
    'Жорын зургийн зохиогч, лиценз одоогоор бүртгэгдээгүй.';

/// Photos in the catalog were cropped, resized, and converted to WebP.
const String mogoPhotoModifiedNote = 'тайрч, хэмжээг өөрчилсөн';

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

/// Small caption under a real recipe photo:
/// «Зураг: author · license · тайрч, хэмжээг өөрчилсөн».
///
/// Author opens [MogoImageCredit.sourceUrl]. License opens
/// [MogoImageCredit.licenseUrl]. Hidden when [credit] cannot be shown.
class RecipePhotoCredit extends StatelessWidget {
  const RecipePhotoCredit({super.key, required this.credit});

  final MogoImageCredit? credit;

  @override
  Widget build(BuildContext context) {
    final credit = this.credit;
    if (credit == null || !credit.isDisplayable) {
      return const SizedBox.shrink();
    }
    final palette = MogoPalette.of(context);
    final captionStyle = MogoTypography.caption.copyWith(
      color: palette.textSecondary,
    );
    return Wrap(
      key: const Key('recipe-photo-credit'),
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(mogoPhotoCreditPrefix, style: captionStyle),
        ),
        if (credit.hasAuthor)
          _PhotoCreditTap(
            key: const Key('recipe-photo-credit-author'),
            label: credit.author!,
            url: credit.sourceUrl,
            style: captionStyle,
          ),
        if (credit.hasAuthor && credit.hasLicense)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(' · ', style: captionStyle),
          ),
        if (credit.hasLicense)
          _PhotoCreditTap(
            key: const Key('recipe-photo-credit-license'),
            label: credit.licenseLabel!,
            url: credit.licenseUrl,
            style: captionStyle,
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(' · ', style: captionStyle),
        ),
        Padding(
          key: const Key('recipe-photo-credit-modified'),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(mogoPhotoModifiedNote, style: captionStyle),
        ),
      ],
    );
  }
}

/// One photo-credit row on the sources screen.
class RecipePhotoCreditTile extends StatelessWidget {
  const RecipePhotoCreditTile({super.key, required this.recipe});

  final MogoRecipe recipe;

  @override
  Widget build(BuildContext context) {
    final credit = recipe.imageCredit;
    if (credit == null || !credit.isDisplayable) {
      return const SizedBox.shrink();
    }
    final palette = MogoPalette.of(context);
    return MogoSoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            recipe.title,
            style: MogoTypography.label.copyWith(color: palette.text),
          ),
          const SizedBox(height: 4),
          if (credit.hasAuthor)
            _PhotoCreditTap(
              label: 'Зохиогч: ${credit.author}',
              url: credit.sourceUrl,
              style: MogoTypography.caption.copyWith(
                color: palette.textSecondary,
              ),
            ),
          if (credit.hasLicense)
            _PhotoCreditTap(
              label: 'Лиценз: ${credit.licenseLabel}',
              url: credit.licenseUrl,
              style: MogoTypography.caption.copyWith(
                color: palette.textSecondary,
              ),
            ),
          Text(
            mogoPhotoModifiedNote,
            key: const Key('recipe-photo-credit-modified'),
            style: MogoTypography.caption.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoCreditTap extends StatelessWidget {
  const _PhotoCreditTap({
    super.key,
    required this.label,
    required this.url,
    required this.style,
  });

  final String label;
  final String? url;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final address = url?.trim() ?? '';
    final text = Text(
      label,
      style: address.isEmpty
          ? style
          : style.copyWith(
              color: palette.coral,
              decoration: TextDecoration.underline,
              decorationColor: palette.coral,
            ),
    );
    if (address.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: text,
      );
    }
    return TextButton(
      onPressed: () => mogoOpenAttributionUrl(context, address),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        minimumSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
        foregroundColor: palette.coral,
        alignment: Alignment.centerLeft,
      ),
      child: text,
    );
  }
}
