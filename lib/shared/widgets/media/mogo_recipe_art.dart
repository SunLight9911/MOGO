import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';

/// Cuisine and meal look used when a recipe has no photograph.
class MogoRecipeLook {
  const MogoRecipeLook({
    required this.colors,
    required this.icon,
    required this.iconColor,
  });

  final List<Color> colors;
  final IconData icon;
  final Color iconColor;
}

/// Deterministic fallback art for a recipe, keyed by id, cuisine, and meal.
abstract final class MogoRecipeArt {
  static const String assetFolder = 'assets/images/recipes/';

  static bool isAssetPath(String? url) {
    final address = url?.trim() ?? '';
    return address.startsWith('assets/');
  }

  static bool isNetworkPath(String? url) {
    final address = url?.trim() ?? '';
    return address.startsWith('https://') || address.startsWith('http://');
  }

  static MogoRecipeLook look({
    String? recipeId,
    String? cuisine,
    String? meal,
  }) {
    final seed = _hash('${recipeId ?? ''}|${cuisine ?? ''}|${meal ?? ''}');
    final base = _cuisineColors(cuisine);
    final shift = (seed % 3) * 0.08;
    final colors = <Color>[
      Color.lerp(base.$1, MogoColors.white, shift)!,
      Color.lerp(base.$2, base.$1, 0.18 + (seed % 5) * 0.04)!,
      Color.lerp(base.$3, MogoColors.cream, shift)!,
    ];
    return MogoRecipeLook(
      colors: colors,
      icon: _mealIcon(meal, seed),
      iconColor: base.$4,
    );
  }

  static (Color, Color, Color, Color) _cuisineColors(String? cuisine) {
    final key = (cuisine ?? '').toLowerCase();
    if (key.contains('монгол')) {
      return (
        const Color(0xFFF3D2B8),
        const Color(0xFFE8B48A),
        const Color(0xFFD7E4C4),
        MogoColors.coralDark,
      );
    }
    if (key.contains('итали')) {
      return (
        const Color(0xFFF6C9B8),
        const Color(0xFFE39A7A),
        const Color(0xFFD5E3B8),
        MogoColors.coral,
      );
    }
    if (key.contains('ази')) {
      return (
        const Color(0xFFF3D7A8),
        const Color(0xFFE0B56A),
        const Color(0xFFC9DDB8),
        MogoColors.warning,
      );
    }
    if (key.contains('америк')) {
      return (
        const Color(0xFFF6D9A8),
        const Color(0xFFE8C07A),
        const Color(0xFFF0C9B4),
        MogoColors.coralDark,
      );
    }
    if (key.contains('европ')) {
      return (
        const Color(0xFFE4D3C4),
        const Color(0xFFD0B8A4),
        const Color(0xFFD4E0C8),
        MogoColors.sageDark,
      );
    }
    if (key.contains('газар')) {
      return (
        const Color(0xFFD5E4C8),
        const Color(0xFFB7CFA4),
        const Color(0xFFF0D7B4),
        MogoColors.sageDark,
      );
    }
    return (
      const Color(0xFFF6E4D4),
      const Color(0xFFE7C8B4),
      const Color(0xFFD7E8C6),
      MogoColors.coral,
    );
  }

  static IconData _mealIcon(String? meal, int seed) {
    final key = meal ?? '';
    if (key.contains('Өглөө')) {
      return seed.isEven
          ? Icons.free_breakfast_rounded
          : Icons.wb_sunny_rounded;
    }
    if (key.contains('Өдөр')) {
      return seed.isEven
          ? Icons.lunch_dining_rounded
          : Icons.ramen_dining_rounded;
    }
    if (key.contains('Орой')) {
      return seed.isEven
          ? Icons.dinner_dining_rounded
          : Icons.soup_kitchen_rounded;
    }
    if (key.contains('Амттан')) {
      return seed.isEven ? Icons.cake_rounded : Icons.icecream_rounded;
    }
    return Icons.restaurant_rounded;
  }

  static int _hash(String value) {
    var hash = 2166136261;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }
}
