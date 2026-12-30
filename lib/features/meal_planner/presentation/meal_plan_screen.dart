import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../catalog/mogo_recipe.dart';
import '../../catalog/mogo_recipe_catalog.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  late int _day;

  static const _shortDays = <String>['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
  static const _longDays = <String>[
    'Даваа',
    'Мягмар',
    'Лхагва',
    'Пүрэв',
    'Баасан',
    'Бямба',
    'Ням',
  ];

  @override
  void initState() {
    super.initState();
    _day = DateTime.now().weekday - 1;
  }

  DateTime get _monday {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
  }

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    final store = MogoStoreScope.of(context);
    final monday = _monday;
    final days = <(String, String)>[
      for (var i = 0; i < 7; i++)
        (_shortDays[i], '${monday.add(Duration(days: i)).day}'),
    ];
    final selected = monday.add(Duration(days: _day));
    final used = <String>{};
    final meals = <(String, String, MogoRecipe)>[
      (
        'Өглөөний цай',
        '08:00',
        MogoRecipeCatalog.pick(
          store.recipes,
          id: 'avocado',
          meal: 'Өглөөний цай',
          used: used,
        ),
      ),
      (
        'Өдрийн хоол',
        '13:00',
        MogoRecipeCatalog.pick(
          store.recipes,
          id: 'teriyaki',
          meal: 'Өдрийн хоол',
          used: used,
        ),
      ),
      (
        'Оройн хоол',
        '19:30',
        MogoRecipeCatalog.pick(
          store.recipes,
          id: 'pasta',
          meal: 'Оройн хоол',
          used: used,
        ),
      ),
    ];

    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Төлөвлөгөө'),
      children: [
        Text(
          '7 ХОНОГИЙН ХООЛНЫ ХУВААРЬ',
          style: MogoTypography.caption.copyWith(
            color: MogoColors.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text('Миний төлөвлөгөө', style: MogoTypography.h1),
        Text(
          'Энэ долоо хоногийн тэнцвэртэй, амттай хоолнууд.',
          style: MogoTypography.body.copyWith(color: MogoColors.textSecondary),
        ),
        const SizedBox(height: 12),
        MogoSoftCard(
          color: MogoColors.mint.withValues(alpha: 0.45),
          child: Row(
            children: [
              const MogoIconDisc(
                icon: Icons.restaurant_menu_rounded,
                background: MogoColors.white,
                foreground: MogoColors.sageDark,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Энэ 7 хоногт', style: MogoTypography.label),
                    Text(
                      '14 хоол төлөвлөсөн · 3 хоосон үлдсэн',
                      style: MogoTypography.caption,
                    ),
                  ],
                ),
              ),
              Text(
                '82%',
                style: MogoTypography.h2.copyWith(color: MogoColors.sageDark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${selected.year} оны ${selected.month}-р сар',
          style: MogoTypography.h3,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final isSelected = index == _day;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => setState(() => _day = index),
                  borderRadius: MogoRadius.buttonAll,
                  child: Container(
                    width: 52,
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? MogoColors.coral : MogoColors.white,
                      borderRadius: MogoRadius.buttonAll,
                      border: Border.all(color: MogoColors.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          days[index].$1,
                          style: MogoTypography.caption.copyWith(
                            color: isSelected
                                ? MogoColors.white
                                : MogoColors.textMuted,
                          ),
                        ),
                        Text(
                          days[index].$2,
                          style: MogoTypography.h3.copyWith(
                            color: isSelected
                                ? MogoColors.white
                                : MogoColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${_longDays[_day]} гараг · ${selected.month}-р сарын ${selected.day}',
          style: MogoTypography.h3,
        ),
        const SizedBox(height: 10),
        for (final meal in meals) ...[
          _MealRow(meal: meal),
          const SizedBox(height: 10),
        ],
        MogoSoftCard(
          onTap: () => mogoToast(
            context,
            MogoFeatures.snackComingSoon
                ? MogoFeatures.comingSoon
                : 'Зууш нэмэх сонголт нээгдлээ.',
          ),
          child: const Row(
            children: [
              MogoIconDisc(icon: Icons.add_rounded, background: MogoColors.oat),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '+ Зууш эсвэл амттан нэмэх',
                      style: MogoTypography.label,
                    ),
                    Text(
                      'Жимстэй тараг эсвэл самар нэмэх үү?',
                      style: MogoTypography.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        MogoWideButton(
          label: 'Худалдаж авах жагсаалт гаргах',
          icon: Icons.shopping_cart_checkout_rounded,
          onPressed: () => router.selectTab(MogoTabIndex.grocery),
        ),
      ],
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({required this.meal});

  final (String, String, MogoRecipe) meal;

  @override
  Widget build(BuildContext context) {
    final recipe = meal.$3;
    return MogoSoftCard(
      onTap: () =>
          MogoScope.of(context).open(MogoPlace.recipe, recipeId: recipe.id),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: MogoRadius.smAll,
            child: SizedBox(
              width: 72,
              height: 72,
              child: MogoPhoto(
                url: recipe.image,
                recipeId: recipe.id,
                cuisine: recipe.cuisine,
                meal: recipe.meal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${meal.$1} · ${meal.$2}', style: MogoTypography.caption),
                Text(
                  recipe.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MogoTypography.label,
                ),
                const SizedBox(height: 4),
                Text(
                  '${recipe.minutes} мин · ${recipe.kcal} ккал · ${recipe.portions}',
                  style: MogoTypography.caption.copyWith(
                    color: MogoColors.sageDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
