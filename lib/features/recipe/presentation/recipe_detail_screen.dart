import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_router.dart';
import '../../../core/state/mogo_store.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../../../shared/widgets/chrome/mogo_chrome.dart';
import '../../../shared/widgets/media/mogo_photo.dart';
import '../../catalog/mogo_demo.dart';
import '../../catalog/recipe_tile.dart';
import '../mogo_amount_label.dart';
import '../recipe_attribution.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});

  final String recipeId;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _servings;
  late Set<int> _checked;

  @override
  void initState() {
    super.initState();
    _loadRecipe();
  }

  @override
  void didUpdateWidget(RecipeDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recipeId != widget.recipeId) {
      _loadRecipe();
    }
  }

  /// Checks start from the pantry. Later toggles stay on this screen.
  void _loadRecipe() {
    final store = MogoStoreScope.read(context);
    final recipe = store.recipeById(widget.recipeId);
    _servings = recipe.baseServings;
    _checked = <int>{
      for (var i = 0; i < recipe.ingredients.length; i++)
        if (store.pantryHas(recipe.ingredients[i].name)) i,
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = MogoStoreScope.of(context);
    final recipe = store.recipeById(widget.recipeId);
    final ingredients = recipe.ingredients;
    final factor = _servings / recipe.baseServings;
    final saved = store.isFavorite(widget.recipeId);
    final missing = <MogoIngredient>[
      for (var i = 0; i < ingredients.length; i++)
        if (!_checked.contains(i)) ingredients[i],
    ];
    final palette = MogoPalette.of(context);
    return MogoScreenScroll(
      bottom: 28,
      header: MogoBackBar(
        title: 'Жор',
        trailing: IconButton(
          tooltip: saved ? 'Хадгалснаас хасах' : 'Хадгалах',
          onPressed: () {
            unawaited(saveFavoriteToggle(context, widget.recipeId));
          },
          icon: Icon(
            saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
          ),
        ),
      ),
      children: [
        ClipRRect(
          borderRadius: MogoRadius.heroAll,
          child: SizedBox(
            height: 240,
            width: double.infinity,
            child: MogoPhoto(
              url: recipe.image,
              recipeId: recipe.id,
              cuisine: recipe.cuisine,
              meal: recipe.meal,
            ),
          ),
        ),
        if (recipe.hasPhoto &&
            (recipe.imageCredit?.isDisplayable ?? false)) ...[
          const SizedBox(height: 4),
          RecipePhotoCredit(credit: recipe.imageCredit),
        ],
        const SizedBox(height: 14),
        Text(
          '${recipe.cuisine} · ${recipe.meal}',
          style: MogoTypography.caption.copyWith(
            color: palette.sage,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          recipe.title,
          style: MogoTypography.h1.copyWith(color: palette.text),
        ),
        const SizedBox(height: 6),
        Text(
          recipe.blurb,
          style: MogoTypography.body.copyWith(color: palette.textSecondary),
        ),
        if (recipe.source != null) ...[
          const SizedBox(height: 12),
          RecipeAttribution(source: recipe.source),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            _Fact(
              icon: Icons.timer_outlined,
              title: '${recipe.minutes} мин',
              detail: 'Хугацаа',
            ),
            _Fact(
              icon: Icons.soup_kitchen_outlined,
              title: recipe.level,
              detail: 'Түвшин',
            ),
            _Fact(
              icon: Icons.local_fire_department_outlined,
              title: '${recipe.kcal} ккал',
              detail: 'Илчлэг',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text('Орц найрлага', style: MogoTypography.h3),
            ),
            Text('$_servings хүний порц', style: MogoTypography.caption),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _RoundIcon(
              icon: Icons.remove_rounded,
              tooltip: 'Порц хасах',
              onTap: () =>
                  setState(() => _servings = (_servings - 1).clamp(1, 8)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('$_servings', style: MogoTypography.h2),
            ),
            _RoundIcon(
              icon: Icons.add_rounded,
              tooltip: 'Порц нэмэх',
              onTap: () =>
                  setState(() => _servings = (_servings + 1).clamp(1, 8)),
            ),
            const Spacer(),
            Text(
              '${_checked.length} / ${ingredients.length} бэлэн',
              style: MogoTypography.caption.copyWith(color: palette.sage),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < ingredients.length; i++)
          CheckboxListTile(
            value: _checked.contains(i),
            onChanged: (value) => setState(() {
              if (value ?? false) {
                _checked.add(i);
              } else {
                _checked.remove(i);
              }
            }),
            activeColor: palette.sage,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(ingredients[i].label, style: MogoTypography.label),
            subtitle: Text(ingredients[i].note, style: MogoTypography.caption),
            secondary: Text(
              MogoAmountLabel.line(
                ingredients[i].amount * factor,
                ingredients[i].unit,
                name: ingredients[i].name,
              ),
              style: MogoTypography.caption,
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: missing.isEmpty
              ? null
              : () async {
                  final added = await store.addIngredientsToGrocery(
                    missing,
                    factor: factor,
                  );
                  if (!context.mounted) {
                    return;
                  }
                  if (added > 0) {
                    mogoToast(context, 'Дутуу $added орцыг сагсанд нэмлээ.');
                  } else {
                    mogoToast(context, 'Эдгээр орц аль хэдийн сагсанд байна');
                  }
                },
          icon: const Icon(Icons.add_shopping_cart_rounded),
          label: Text('Дутуу ${missing.length} орцыг сагсанд нэмэх'),
        ),
        const SizedBox(height: 18),
        const Text('Хийх дараалал', style: MogoTypography.h3),
        const SizedBox(height: 8),
        for (var i = 0; i < recipe.steps.length; i++)
          _Step(
            index: '${i + 1}',
            title: recipe.steps[i].title,
            time: recipe.steps[i].timeLabel,
            body: recipe.steps[i].body,
          ),
        const SizedBox(height: 16),
        MogoWideButton(
          label: 'Хоол хийж эхлэх',
          icon: Icons.soup_kitchen_rounded,
          onPressed: () => MogoScope.of(context).open(MogoPlace.cooking),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.title, required this.detail});

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: MogoSoftCard(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: palette.coral, size: 18),
              const SizedBox(height: 6),
              Text(title, style: MogoTypography.label),
              Text(detail, style: MogoTypography.caption),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, size: 22),
      style: IconButton.styleFrom(
        backgroundColor: palette.sand,
        foregroundColor: palette.text,
        minimumSize: const Size(48, 48),
        fixedSize: const Size(48, 48),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.title,
    required this.time,
    required this.body,
  });

  final String index;
  final String title;
  final String time;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: palette.coralSoft,
            child: Text(
              index,
              style: MogoTypography.label.copyWith(color: palette.coral),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title · $time',
                  style: MogoTypography.label.copyWith(color: palette.text),
                ),
                Text(
                  body,
                  style: MogoTypography.body.copyWith(
                    color: palette.textSecondary,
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
