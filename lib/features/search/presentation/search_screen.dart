import 'package:flutter/material.dart';

import '../../../core/state/mogo_store.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../catalog/recipe_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _recent = <String>[
    'Тахианы мах',
    'Өглөөний цай',
    'Бууз',
    '20 минутын хоол',
    'Цөцгийтэй паста',
  ];
  static const _quick = <String>[
    'Бүгд',
    '< 25 мин',
    'Хялбар жор',
    'Гэрт байгаа орцоор',
  ];

  final TextEditingController _query = TextEditingController();
  int _quickIndex = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = MogoStoreScope.of(context);
    final text = _query.text.trim().toLowerCase();
    final results = store.recipes.where((recipe) {
      final matchesText =
          text.isEmpty ||
          recipe.title.toLowerCase().contains(text) ||
          recipe.cuisine.toLowerCase().contains(text) ||
          recipe.meal.toLowerCase().contains(text) ||
          recipe.tags.any((tag) => tag.contains(text)) ||
          recipe.ingredients.any(
            (item) =>
                item.name.contains(text) ||
                item.label.toLowerCase().contains(text),
          );
      final quick = switch (_quickIndex) {
        1 => recipe.minutes < 25,
        2 => recipe.level == 'Хялбар',
        3 => store.isReady(recipe.id),
        _ => true,
      };
      return matchesText && quick;
    }).toList();

    return MogoScreenScroll(
      header: const MogoBackBar(title: 'Хайлт'),
      children: [
        TextField(
          controller: _query,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Жор, орц хайх',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(
              tooltip: 'Арилгах',
              onPressed: () {
                _query.clear();
                setState(() {});
              },
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Сүүлийн хайлтууд', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _recent)
              ActionChip(
                label: Text(item),
                onPressed: () {
                  _query.text = item;
                  setState(() {});
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('Хурдан шүүлтүүр', style: MogoTypography.h3),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (var i = 0; i < _quick.length; i++)
              ChoiceChip(
                label: Text(_quick[i]),
                selected: _quickIndex == i,
                showCheckmark: false,
                onSelected: (_) => setState(() => _quickIndex = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Хайлтын илэрц (${results.length} жор)', style: MogoTypography.h3),
        const SizedBox(height: 10),
        if (results.isEmpty)
          const MogoSoftCard(
            child: Text(
              'Хайж буй жороо олсонгүй. MOGO AI тогоочоос асууж болно.',
              style: MogoTypography.body,
            ),
          )
        else
          for (var i = 0; i < results.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: RecipeTile(recipe: results[i])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < results.length
                        ? RecipeTile(recipe: results[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
