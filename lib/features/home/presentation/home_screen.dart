import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/constants/mogo_copy.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../catalog/mogo_recipe.dart';
import '../../catalog/mogo_recipe_catalog.dart';
import '../../catalog/recipe_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _chips = <String>[
    '⚡ 20 минут',
    '🥬 Хөргөгчинд буйгаар',
    '🌙 Хөнгөн орой',
    '🌿 Цагаан хоол',
  ];
  static const _categories = <(String, String, String)>[
    ('🍳', 'Өглөө', 'Тост, өндөг'),
    ('🍲', 'Өдөр', 'Шөл, цуйван'),
    ('🍝', 'Орой', 'Паста, махан'),
    ('🧁', 'Амттан', 'Бялуу, десерт'),
    ('🥗', 'Эрүүл', 'Салат, ногоо'),
  ];

  int _chip = 0;
  int _category = 2;

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    final store = MogoStoreScope.of(context);
    final used = <String>{};
    final hero = MogoRecipeCatalog.pick(store.recipes, id: 'pasta', used: used);
    final picks = <MogoRecipe>[
      MogoRecipeCatalog.pick(store.recipes, id: 'khuushuur', used: used),
      MogoRecipeCatalog.pick(store.recipes, id: 'noodles', used: used),
    ];
    final dinner = MogoRecipeCatalog.pick(
      store.recipes,
      id: 'pasta',
      meal: 'Оройн хоол',
    );

    final palette = MogoPalette.of(context);
    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Нүүр'),
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                MogoCopy.homeGreeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MogoTypography.h1.copyWith(
                  fontSize: 16,
                  height: 1.3,
                  color: palette.text,
                ),
              ),
            ),
            if (MogoFeatures.showFakeHomeSocial) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.mint.withValues(alpha: 0.7),
                    borderRadius: MogoRadius.pillAll,
                  ),
                  child: Text(
                    'Улаанбаатар · Нартай',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MogoTypography.caption.copyWith(
                      color: palette.sage,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: MogoSpacing.space8),
        Text(
          MogoCopy.homeQuestion,
          style: MogoTypography.display.copyWith(color: palette.text),
        ),
        const SizedBox(height: MogoSpacing.space16),
        MogoSoftCard(
          color: palette.sand,
          elevated: true,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const MogoIconDisc(
                    icon: Icons.restaurant_menu_rounded,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MOGO ТАНИН МЭДЭХҮЙ',
                          style: MogoTypography.caption.copyWith(
                            color: palette.coral,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                        Text(
                          'Хоолны санаа хэрэгтэй юу?',
                          style: MogoTypography.h3.copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Цаг хугацаа, гэрт байгаа орц болон төсөвтөө тааруулан төгс зоогийг нэг минутад сонгоорой.',
                style: MogoTypography.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _chips.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_chips[i]),
                          selected: _chip == i,
                          onSelected: (_) => setState(() => _chip = i),
                          showCheckmark: false,
                          selectedColor: palette.card,
                          backgroundColor: palette.high,
                          labelStyle: MogoTypography.caption.copyWith(
                            color: _chip == i
                                ? palette.text
                                : palette.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              MogoWideButton(
                label: 'Хоол санал болгох ✨',
                icon: Icons.auto_awesome,
                onPressed: () => router.open(
                  MogoFeatures.showAssistant
                      ? MogoPlace.assistant
                      : MogoPlace.search,
                  showNav: !MogoFeatures.showAssistant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        MogoSoftCard(
          color: palette.muted,
          onTap: () => router.open(MogoPlace.pantry, showNav: true),
          child: Row(
            children: [
              MogoIconDisc(
                icon: Icons.kitchen_rounded,
                background: palette.mint,
                foreground: palette.sage,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Миний гал тогоо', style: MogoTypography.h3),
                    Text(
                      '${store.pantry.length} орц бэлэн · ${store.readyRecipes().length} жор хийх боломжтой',
                      style: MogoTypography.caption,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: palette.textMuted),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(
              child: Text('Ангилал сонгох', style: MogoTypography.h3),
            ),
            TextButton(
              onPressed: () => router.open(MogoPlace.search, showNav: true),
              child: const Text('Бүгд →'),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var index = 0; index < _categories.length; index++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _category = index),
                      borderRadius: MogoRadius.cardAll,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 96,
                          minHeight: MogoSpacing.tapTarget,
                        ),
                        child: Container(
                          width: 96,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: index == _category
                                ? palette.coralSoft
                                : palette.card,
                            borderRadius: MogoRadius.cardAll,
                            border: Border.all(color: palette.border),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _categories[index].$1,
                                style: const TextStyle(fontSize: 24),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _categories[index].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MogoTypography.label.copyWith(
                                  color: index == _category
                                      ? palette.coral
                                      : palette.text,
                                ),
                              ),
                              Text(
                                _categories[index].$3,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: MogoTypography.caption.copyWith(
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: palette.coral,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Өнөөдрийн онцлох', style: MogoTypography.h3),
            ),
            Text(
              'ТОГООЧИЙН СОНГОЛТ',
              style: MogoTypography.caption.copyWith(
                letterSpacing: 0.6,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _Hero(recipe: hero),
        const SizedBox(height: 14),
        MogoSoftCard(
          color: palette.oat.withValues(alpha: 0.55),
          onTap: () => router.selectTab(MogoTabIndex.plan),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: MogoRadius.smAll,
                ),
                child: MogoFeatures.showFakeHomeSocial
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'ЛХАГВА',
                              style: MogoTypography.caption.copyWith(
                                color: MogoColors.coral,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '24',
                              style: MogoTypography.h3.copyWith(fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : Icon(Icons.calendar_today_rounded, color: palette.coral),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Оройн хоол төлөвлөгөө',
                      style: MogoTypography.caption,
                    ),
                    Text(
                      dinner.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MogoTypography.label,
                    ),
                  ],
                ),
              ),
              MogoIconDisc(
                icon: Icons.calendar_today_rounded,
                background: palette.card,
                size: 36,
                iconSize: 18,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text('Танд санал болгож байна', style: MogoTypography.h3),
        Text(
          'Таны өмнөх хайлт болон сонирхолд тулгуурлав',
          style: MogoTypography.caption,
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final recipe in picks) ...[
              Expanded(child: RecipeTile(recipe: recipe)),
              if (recipe != picks.last) const SizedBox(width: 12),
            ],
          ],
        ),
        const SizedBox(height: 16),
        MogoSoftCard(
          color: palette.muted,
          child: Row(
            children: [
              const MogoIconDisc(icon: Icons.local_florist_rounded, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '"Амттай хоол гэдэг бол сэтгэл зүрхээ хуваалцах хамгийн энгийн арга."\n— MOGO Мастер тогооч',
                  style: MogoTypography.body.copyWith(
                    fontStyle: FontStyle.italic,
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.recipe});

  final MogoRecipe recipe;

  @override
  Widget build(BuildContext context) {
    return MogoSoftCard(
      padding: EdgeInsets.zero,
      onTap: () =>
          MogoScope.of(context).open(MogoPlace.recipe, recipeId: recipe.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 230,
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
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Color(0x33000000),
                        Color(0x00000000),
                        Color(0x99000000),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: MogoPalette.of(context).card
                              .withValues(alpha: 0.92),
                          borderRadius: MogoRadius.pillAll,
                        ),
                        child: Text(
                          'Онцгой жорын сонголт',
                          style: MogoTypography.caption.copyWith(
                            color: MogoPalette.of(context).text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      RecipeFavoriteButton(
                        recipeId: recipe.id,
                        iconSize: 24,
                        padding: 8,
                        background: MogoPalette.of(context).card,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _Badge(
                        icon: Icons.schedule_rounded,
                        label: '${recipe.minutes} мин',
                      ),
                      _Badge(
                        icon: Icons.soup_kitchen_rounded,
                        label: recipe.level,
                      ),
                      if (recipe.rating != null)
                        _Badge(
                          icon: Icons.star_rounded,
                          label: recipe.rating!.toStringAsFixed(1),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${recipe.cuisine.toUpperCase()}  ·  ${recipe.portions}',
                  style: MogoTypography.caption.copyWith(
                    color: MogoPalette.of(context).sage,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  recipe.title,
                  style: MogoTypography.h2.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 6),
                Text(
                  recipe.blurb,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: MogoTypography.body.copyWith(
                    color: MogoPalette.of(context).textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (MogoFeatures.showFakeHomeSocial)
                      Text('+8 найз хийсэн', style: MogoTypography.caption),
                    const Spacer(),
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () =>
                          MogoScope.of(context)
                              .open(MogoPlace.recipe, recipeId: recipe.id),
                      child: const Text('Жор үзэх →'),
                    ),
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

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: MogoPalette.of(context).card.withValues(alpha: 0.92),
        borderRadius: MogoRadius.smAll,
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: MogoPalette.of(context).coral),
          const SizedBox(width: 4),
          Text(
            label,
            style: MogoTypography.caption.copyWith(
              color: MogoPalette.of(context).text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
