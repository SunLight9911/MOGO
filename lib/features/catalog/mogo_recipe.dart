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

/// Where a recipe came from. CC recipes keep the upstream title, author,
/// and license. MOGO-original recipes have no third-party source.
class MogoRecipeSource {
  const MogoRecipeSource({
    required this.title,
    required this.license,
    this.url,
    this.author,
    this.licenseUrl,
    this.modified = false,
  });

  final String title;
  final String? url;
  final String? author;
  final String license;
  final String? licenseUrl;

  /// True when MOGO translated or adapted the upstream text.
  final bool modified;

  bool get isOriginal => license == 'MOGO-original';

  bool get isCreativeCommons => license.startsWith('CC');

  /// Short license name for the cook, such as «CC BY-SA 4.0».
  String get licenseLabel {
    return switch (license) {
      'CC-BY-4.0' => 'CC BY 4.0',
      'CC-BY-SA-3.0' => 'CC BY-SA 3.0',
      'CC-BY-SA-4.0' => 'CC BY-SA 4.0',
      'CC0-1.0' => 'CC0 1.0',
      'public-domain' => 'Нийтийн эзэмшил',
      'MOGO-original' => 'MOGO жор',
      _ => license,
    };
  }
}

/// Photo credit for a recipe image. Missing keys stay null.
///
/// A credit is [isDisplayable] only when it names an author or a license.
/// [licenseUrl] and [sourceUrl] are kept only when they are http or https.
class MogoImageCredit {
  const MogoImageCredit({
    this.author,
    this.license,
    this.licenseUrl,
    this.sourceUrl,
  });

  final String? author;
  final String? license;
  final String? licenseUrl;
  final String? sourceUrl;

  bool get hasAuthor => author != null && author!.isNotEmpty;

  bool get hasLicense => license != null && license!.isNotEmpty;

  /// Enough copy to show a caption or a sources-screen row.
  bool get isDisplayable => hasAuthor || hasLicense;

  /// Short license name for the cook, such as «CC BY-SA 4.0».
  String? get licenseLabel {
    final value = license;
    if (value == null || value.isEmpty) {
      return null;
    }
    return switch (value) {
      'CC-BY-4.0' || 'CC BY 4.0' => 'CC BY 4.0',
      'CC-BY-2.0' || 'CC BY 2.0' => 'CC BY 2.0',
      'CC-BY-SA-4.0' || 'CC BY-SA 4.0' => 'CC BY-SA 4.0',
      'CC-BY-SA-3.0' || 'CC BY-SA 3.0' => 'CC BY-SA 3.0',
      'CC-BY-SA-2.0' || 'CC BY-SA 2.0' => 'CC BY-SA 2.0',
      'CC-BY-SA-1.0' || 'CC BY-SA 1.0' => 'CC BY-SA 1.0',
      'CC0-1.0' || 'CC0' || 'CC0 1.0' => 'CC0 1.0',
      'public-domain' || 'Public domain' => 'Нийтийн эзэмшил',
      _ => value,
    };
  }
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
    required this.level,
    required this.kcal,
    required this.portions,
    required this.baseServings,
    required this.ingredients,
    required this.steps,
    required this.tags,
    this.rating,
    this.image,
    this.source,
    this.imageCredit,
    this.favorite = false,
  }) : assert(baseServings > 0);

  final String id;
  final String title;
  final String blurb;
  final String cuisine;
  final String meal;
  final String level;
  final int kcal;

  /// Omitted when the recipe has no reviewed score. The catalog JSON does
  /// not carry ratings, so loaded recipes leave this null.
  final double? rating;

  /// Photo URL. Null or blank surfaces use the plate fallback.
  final String? image;
  final String portions;

  /// Portion count the [ingredients] amounts are written for.
  final int baseServings;
  final List<MogoIngredient> ingredients;
  final List<MogoRecipeStep> steps;

  /// Active minutes: step timers added together, nearest minute.
  /// A plating step with no timer does not add time.
  int get minutes {
    final seconds = steps.fold<int>(
      0,
      (total, step) => total + (step.timerSeconds ?? 0),
    );
    return (seconds / 60).round();
  }

  /// Lowercase filter tags. `хурдан` is only for a short active time.
  final List<String> tags;
  final bool favorite;

  /// Attribution. Null on the in-memory demo fixtures.
  final MogoRecipeSource? source;

  /// Photo credit. Null when the catalog omits it or it cannot be shown.
  final MogoImageCredit? imageCredit;

  /// True when [image] is a non-blank path the photo widget can load.
  bool get hasPhoto {
    final path = image?.trim() ?? '';
    return path.isNotEmpty;
  }
}
