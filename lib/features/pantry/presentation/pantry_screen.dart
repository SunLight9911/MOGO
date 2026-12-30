import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';

String _readyBadge(MogoPantryCoverage coverage) {
  final missing = coverage.considered - coverage.matched;
  return missing == 0 ? 'Бүх орц бэлэн' : '$missing орц дутуу';
}

String _readyLine(MogoPantryCoverage coverage) {
  return '${coverage.matched}/${coverage.considered} орц бэлэн';
}

class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    final store = MogoStoreScope.of(context);
    final expiring = [
      for (final item in store.pantry)
        if (item.expiryLabel != null) item,
    ];
    final stock = [
      for (final item in store.pantry)
        if (item.expiryLabel == null) item,
    ];

    final palette = MogoPalette.of(context);
    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Гал тогоо'),
      children: [
        Text(
          'УХААЛАГ ХӨРГӨГЧ',
          style: MogoTypography.caption.copyWith(
            color: palette.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          'Миний гал тогоо',
          style: MogoTypography.h1.copyWith(color: palette.text),
        ),
        Text(
          'Гэрт байгаа орцоо бүртгээд шинэ, амтат хоолны санаагаа аваарай.',
          style: MogoTypography.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Count(
                value: '${store.pantry.length}',
                label: 'бэлэн орц',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Count(
                value: '${expiring.length}',
                label: 'дуусах дөхсөн',
                alert: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Count(
                value: '${store.readyRecipes().length}',
                label: 'жор боломжтой',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Хугацаа дуусах дөхсөн', style: MogoTypography.h3),
        const SizedBox(height: 8),
        if (expiring.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Text(
                'Хугацаа дуусах дөхсөн орц алга.',
                style: MogoTypography.body,
              ),
            ),
          ),
        for (final item in expiring)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Row(
                children: [
                  const MogoIconDisc(
                    icon: Icons.hourglass_bottom_rounded,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.label, style: MogoTypography.label),
                        Text(item.detail, style: MogoTypography.caption),
                      ],
                    ),
                  ),
                  Text(
                    item.expiryLabel!,
                    style: MogoTypography.caption.copyWith(
                      color: palette.coral,
                    ),
                  ),
                ],
              ),
            ),
          ),
        MogoWideButton(
          label: 'Эдгээрээр хоол хийх',
          icon: Icons.auto_fix_high_rounded,
          onPressed: () => router.open(
            MogoFeatures.showAssistant ? MogoPlace.assistant : MogoPlace.search,
            showNav: !MogoFeatures.showAssistant,
          ),
        ),
        const SizedBox(height: 16),
        const Text('Орцоор хийж болох хоол', style: MogoTypography.h3),
        const SizedBox(height: 8),
        if (store.readyRecipes().isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Text(
                'Одоогоор гал тогооны орцоор бэлэн жор алга. Орц нэмээд дахин үзнэ үү.',
                style: MogoTypography.body,
              ),
            ),
          ),
        for (final recipe in store.readyRecipes()) ...[
          _Cookable(
            recipeId: recipe.id,
            badge: _readyBadge(store.pantryCoverage(recipe.id)),
            ready: _readyLine(store.pantryCoverage(recipe.id)),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 16),
        const Text('Орцын жагсаалт', style: MogoTypography.h3),
        const SizedBox(height: 8),
        if (store.pantry.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Text(
                'Гал тогоо хоосон байна. Орц нэмээд эхлээрэй.',
                style: MogoTypography.body,
              ),
            ),
          ),
        for (final item in stock)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Row(
                children: [
                  MogoIconDisc(
                    icon: Icons.restaurant_rounded,
                    background: palette.sand,
                    foreground: palette.text,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.label, style: MogoTypography.label),
                        Text(item.detail, style: MogoTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        MogoWideButton(
          label: 'Орц шинээр нэмэх',
          icon: Icons.add_rounded,
          onPressed: () => router.open(MogoPlace.addIngredient),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label, this.alert = false});

  final String value;
  final String label;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return MogoSoftCard(
      color: alert ? palette.coralSoft : palette.card,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(value, style: MogoTypography.h2.copyWith(color: palette.text)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: MogoTypography.caption.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cookable extends StatelessWidget {
  const _Cookable({
    required this.recipeId,
    required this.badge,
    required this.ready,
  });

  final String recipeId;
  final String badge;
  final String ready;

  @override
  Widget build(BuildContext context) {
    final recipe = MogoStoreScope.read(context).recipeById(recipeId);
    final palette = MogoPalette.of(context);
    return MogoSoftCard(
      padding: EdgeInsets.zero,
      onTap: () =>
          MogoScope.of(context).open(MogoPlace.recipe, recipeId: recipe.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 140,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: MogoPhoto(
                    url: recipe.image,
                    recipeId: recipe.id,
                    cuisine: recipe.cuisine,
                    meal: recipe.meal,
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.card.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      badge,
                      style: MogoTypography.caption.copyWith(
                        color: palette.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(recipe.title, style: MogoTypography.label),
                Text(
                  recipe.blurb,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MogoTypography.caption,
                ),
                const SizedBox(height: 4),
                Text(
                  ready,
                  style: MogoTypography.caption.copyWith(color: palette.sage),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
