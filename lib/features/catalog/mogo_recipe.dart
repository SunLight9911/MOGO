/// One ingredient line on a recipe.
///
/// [name] is the canonical matching key: lowercase, trimmed, single spaces,
/// no amounts or preparation. The same real ingredient uses the same [name]
/// on every recipe so a later pantry match can compare keys directly.
/// [label], [amount], and [unit] are what the cook sees.
class MogoIngredient {
  const MogoIngredient({
    required this.name,
    required this.label,
    required this.note,
    required this.amount,
    required this.unit,
  });

  final String name;
  final String label;
  final String note;
  final double amount;
  final String unit;
}

/// One cooking step. [timerSeconds] is omitted when the step has no countdown.
class MogoRecipeStep {
  const MogoRecipeStep({
    required this.title,
    required this.body,
    required this.timeLabel,
    this.timerSeconds,
    this.tip,
  });

  final String title;
  final String body;
  final String timeLabel;
  final int? timerSeconds;
  final String? tip;
}

class MogoRecipe {
  const MogoRecipe({
    required this.id,
    required this.title,
    required this.blurb,
    required this.cuisine,
    required this.meal,
    required this.minutes,
    required this.level,
    required this.kcal,
    required this.rating,
    required this.image,
    required this.portions,
    required this.baseServings,
    required this.ingredients,
    required this.steps,
    required this.tags,
    this.favorite = false,
  }) : assert(baseServings > 0);

  final String id;
  final String title;
  final String blurb;
  final String cuisine;
  final String meal;
  final int minutes;
  final String level;
  final int kcal;
  final double rating;
  final String image;
  final String portions;

  /// Portion count the [ingredients] amounts are written for.
  final int baseServings;
  final List<MogoIngredient> ingredients;
  final List<MogoRecipeStep> steps;

  /// Lowercase filter tags, such as эрүүл or хурдан.
  final List<String> tags;
  final bool favorite;
}
