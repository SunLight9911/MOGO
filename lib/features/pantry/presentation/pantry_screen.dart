import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../catalog/mogo_demo.dart';

class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    const expiring = <(String, String, String)>[
      ('33% Шингэн цөцгий', '250 мл үлдсэн', 'Маргааш'),
      ('Шинэхэн бууцай', 'Багц (200 г)', '2 хоногийн дараа'),
      ('Үхрийн шинэ татсан мах', '400 г', '3 хоногийн дараа'),
    ];
    const stock = <(String, String)>[
      ('Тахианы цээж мах', '500 грамм · 45 хоногийн нөөц'),
      ('Өндөг', '8 ширхэг · 5 хоног үлдсэн'),
      ('Пармезан бяслаг', '150 грамм · 12 хоног үлдсэн'),
      ('Бөөрөнхий сонгино', '1.2 кг · Хуурай сэрүүн газар'),
      ('Сармис', '4 хумс · 18 хоног хадгалагдана'),
    ];

    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Home'),
      children: [
        Text(
          'УХААЛАГ ХӨРГӨГЧ',
          style: MogoTypography.caption.copyWith(
            color: MogoColors.coral,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Text('Миний гал тогоо', style: MogoTypography.h1),
        Text(
          'Гэрт байгаа орцоо бүртгээд шинэ, амтат хоолны санаагаа аваарай.',
          style: MogoTypography.body.copyWith(color: MogoColors.textSecondary),
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(
              child: _Count(value: '18', label: 'бэлэн орц'),
            ),
            SizedBox(width: 8),
            Expanded(
              child: _Count(value: '3', label: 'дуусах дөхсөн', alert: true),
            ),
            SizedBox(width: 8),
            Expanded(
              child: _Count(value: '14', label: 'жор боломжтой'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Хугацаа дуусах дөхсөн', style: MogoTypography.h3),
        const SizedBox(height: 8),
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
                        Text(item.$1, style: MogoTypography.label),
                        Text(item.$2, style: MogoTypography.caption),
                      ],
                    ),
                  ),
                  Text(
                    item.$3,
                    style: MogoTypography.caption.copyWith(
                      color: MogoColors.coral,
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
        _Cookable(
          recipeId: 'eggs',
          badge: '100% орц бүрдсэн',
          ready: '4/4 орц бэлэн',
        ),
        const SizedBox(height: 8),
        _Cookable(
          recipeId: 'soup',
          badge: '1 орц дутуу',
          ready: '5/6 орц бэлэн',
        ),
        const SizedBox(height: 16),
        const Text('Орцын жагсаалт', style: MogoTypography.h3),
        const SizedBox(height: 8),
        for (final item in stock)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MogoSoftCard(
              child: Row(
                children: [
                  const MogoIconDisc(
                    icon: Icons.restaurant_rounded,
                    background: MogoColors.sand,
                    foreground: MogoColors.text,
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.$1, style: MogoTypography.label),
                        Text(item.$2, style: MogoTypography.caption),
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
    return MogoSoftCard(
      color: alert ? MogoColors.coralSoft : MogoColors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text(value, style: MogoTypography.h2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: MogoTypography.caption,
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
    final recipe = MogoDemo.byId(recipeId);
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
                  child: MogoPhoto(url: recipe.image),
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
                      color: MogoColors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(badge, style: MogoTypography.caption),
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
