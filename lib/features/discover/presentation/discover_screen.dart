import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/constants/mogo_copy.dart';
import '../../../core/constants/mogo_features.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/feedback/mogo_empty_state.dart';
import '../../catalog/recipe_tile.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  static const _filters = <String>[
    'Бүгд',
    'Өглөөний цай',
    'Өдрийн хоол',
    'Оройн хоол',
    'Амттан',
  ];

  int _filter = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    final store = MogoStoreScope.of(context);
    final saved = store.recipes.where((recipe) {
      if (!store.isFavorite(recipe.id)) {
        return false;
      }
      final meal = _filters[_filter];
      final matchesMeal =
          _filter == 0 || recipe.meal == meal || recipe.cuisine == meal;
      final matchesQuery =
          _query.isEmpty ||
          recipe.title.toLowerCase().contains(_query.toLowerCase());
      return matchesMeal && matchesQuery;
    }).toList();

    return MogoScreenScroll(
      header: const MogoTopBar(pill: 'Нээх'),
      children: [
        Text(
          'ХАДГАЛСАН ЖОРУУД',
          style: MogoTypography.caption.copyWith(
            color: palette.coral,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Миний дуртай',
          style: MogoTypography.h1.copyWith(color: palette.text),
        ),
        Text(
          'Сэтгэл шингээн бэлтгэдэг өдөр тутмын болон баярын ширээний амтат тэмдэглэлүүд.',
          style: MogoTypography.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            hintText: 'Дуртай жороо хайх...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _filters.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_filters[i]),
                    selected: _filter == i,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _filter = i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (saved.isEmpty)
          MogoEmptyState(
            title: MogoCopy.favoritesEmptyTitle,
            message: _query.isEmpty && _filter == 0
                ? MogoCopy.favoritesEmptyMessage
                : 'Таны хайсан үгэнд тохирох хадгалсан жор одоогоор байхгүй байна.',
            icon: Icons.favorite_border_rounded,
            actionLabel: MogoCopy.favoritesEmptyAction,
            onAction: () =>
                MogoScope.of(context).open(MogoPlace.search, showNav: true),
          )
        else
          for (var i = 0; i < saved.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: RecipeTile(recipe: saved[i])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < saved.length
                        ? RecipeTile(recipe: saved[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        if (MogoFeatures.showAddCollection) ...[
          const SizedBox(height: 8),
          MogoSoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Шинэ цуглуулга үүсгэх', style: MogoTypography.h3),
                const SizedBox(height: 4),
                Text(
                  'Бямба гарагийн зоог, баярын амттан зэргээр ангилан цэгцлээрэй.',
                  style: MogoTypography.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () =>
                      mogoToast(context, 'Цуглуулга нэмэх талбар нээгдлээ.'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Цуглуулга нэмэх'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
