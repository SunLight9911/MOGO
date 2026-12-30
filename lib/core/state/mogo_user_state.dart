/// Older pepper keys saved before the canonical rename.
const Map<String, String> mogoIngredientAliases = <String, String>{
  'хар перец': 'хар чинжүү',
  'перец': 'чинжүү',
  'перц': 'чинжүү',
};

/// Canonical ingredient key: lowercase, trimmed, single spaces.
///
/// «хар перец» becomes «хар чинжүү». Bare «перец» and «перц» become «чинжүү».
String mogoCanonicalName(String value) {
  final key = value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return mogoIngredientAliases[key] ?? key;
}

/// One row per canonical pantry name. The first row wins.
List<MogoPantryItem> mogoCanonicalPantry(List<MogoPantryItem> items) {
  final seen = <String>{};
  final out = <MogoPantryItem>[];
  for (final item in items) {
    final name = mogoCanonicalName(item.name);
    if (name.isNotEmpty && !seen.add(name)) {
      continue;
    }
    out.add(
      MogoPantryItem(
        id: item.id,
        name: name,
        label: item.label,
        detail: item.detail,
        expiryLabel: item.expiryLabel,
      ),
    );
  }
  return out;
}

String? mogoUnitFromAmount(String amount) {
  final parts = amount.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) {
    return null;
  }
  final unit = parts.last;
  if (unit.isEmpty || unit.length > 32) {
    return null;
  }
  return unit;
}

/// Dedupe key matching the backend unique constraints.
///
/// Meal-plan rows: origin + planWeek + ingredientName + unit.
/// Manual rows: origin + ingredientName + unit.
/// A missing unit does not collapse rows, because the server unique
/// indexes only apply when unit is set.
String mogoGroceryDedupeKey(MogoGroceryItem item) {
  final name = mogoCanonicalName(item.ingredientName);
  final unit = (item.unit ?? mogoUnitFromAmount(item.amount) ?? '').trim();
  if (unit.isEmpty) {
    return 'id|${item.id}';
  }
  if (item.origin == 'meal-plan') {
    return 'meal-plan|${item.planWeek ?? ''}|$name|$unit';
  }
  return 'manual|$name|$unit';
}

/// One grocery row per backend unique key. The first row wins.
List<MogoGroceryItem> mogoCanonicalGrocery(List<MogoGroceryItem> items) {
  final seen = <String>{};
  final out = <MogoGroceryItem>[];
  for (final item in items) {
    final name = mogoCanonicalName(item.ingredientName);
    if (name.isNotEmpty && !seen.add(mogoGroceryDedupeKey(item))) {
      continue;
    }
    out.add(
      MogoGroceryItem(
        id: item.id,
        name: item.name,
        note: item.note,
        amount: item.amount,
        checked: item.checked,
        group: item.group,
        ingredientName: name,
        origin: item.origin,
        planWeek: item.planWeek,
        unit: item.unit,
      ),
    );
  }
  return out;
}

/// One line on the grocery list.
class MogoGroceryItem {
  const MogoGroceryItem({
    required this.id,
    required this.name,
    required this.note,
    required this.amount,
    required this.checked,
    required this.group,
    required this.ingredientName,
    this.origin = 'manual',
    this.planWeek,
    this.unit,
  });

  final String id;
  final String name;
  final String note;
  final String amount;
  final bool checked;
  final String group;

  /// Canonical ingredient key used to avoid duplicate rows.
  final String ingredientName;

  /// Server origin. Manual rows stay `manual`.
  final String origin;

  /// Meal-plan week for imported rows. Null on a manual row.
  final String? planWeek;

  /// Unit from the recipe or the display amount. Part of the server key.
  final String? unit;

  MogoGroceryItem copyWith({bool? checked}) {
    return MogoGroceryItem(
      id: id,
      name: name,
      note: note,
      amount: amount,
      checked: checked ?? this.checked,
      group: group,
      ingredientName: ingredientName,
      origin: origin,
      planWeek: planWeek,
      unit: unit,
    );
  }
}

/// One pantry row. [name] is the canonical ingredient key.
class MogoPantryItem {
  const MogoPantryItem({
    required this.id,
    required this.name,
    required this.label,
    required this.detail,
    this.expiryLabel,
  });

  final String id;
  final String name;
  final String label;
  final String detail;

  /// Set for rows in the "expiring" section.
  final String? expiryLabel;

  bool get expiring => expiryLabel != null;
}

/// One planned meal on a Monday-start week.
class MogoMealSlot {
  const MogoMealSlot({
    required this.id,
    required this.date,
    required this.meal,
    required this.time,
    required this.recipeId,
    this.note,
  });

  final String id;
  final String date;
  final String meal;
  final String time;
  final String recipeId;
  final String? note;
}

/// A stored week of meal slots. Empty when the cook has not saved a plan.
class MogoMealPlan {
  const MogoMealPlan({required this.weekStart, required this.slots});

  factory MogoMealPlan.empty(String weekStart) {
    return MogoMealPlan(weekStart: weekStart, slots: const <MogoMealSlot>[]);
  }

  final String weekStart;
  final List<MogoMealSlot> slots;

  bool get isEmpty => slots.isEmpty;

  List<MogoMealSlot> slotsOn(String date) {
    return <MogoMealSlot>[
      for (final slot in slots)
        if (slot.date == date) slot,
    ];
  }
}

/// Saved taste preferences. Lists are copied and not mutated.
class MogoPreferences {
  MogoPreferences({
    List<int> cuisineIndexes = const <int>[0, 1],
    List<int> dietIndexes = const <int>[0],
    List<String> avoid = _defaultAvoid,
    this.timeIndex = 0,
    this.people = 2,
  }) : cuisineIndexes = List<int>.unmodifiable(cuisineIndexes),
       dietIndexes = List<int>.unmodifiable(dietIndexes),
       avoid = List<String>.unmodifiable(avoid);

  static const List<String> _defaultAvoid = <String>[
    'Самар',
    'Хатуу сармис',
    'Далайн сам хорхой',
  ];

  static final MogoPreferences defaults = MogoPreferences();

  final List<int> cuisineIndexes;
  final List<int> dietIndexes;
  final List<String> avoid;
  final int timeIndex;
  final int people;

  @override
  bool operator ==(Object other) {
    return other is MogoPreferences &&
        timeIndex == other.timeIndex &&
        people == other.people &&
        _same(cuisineIndexes, other.cuisineIndexes) &&
        _same(dietIndexes, other.dietIndexes) &&
        _same(avoid, other.avoid);
  }

  @override
  int get hashCode => Object.hash(
    timeIndex,
    people,
    Object.hashAll(cuisineIndexes),
    Object.hashAll(dietIndexes),
    Object.hashAll(avoid),
  );

  static bool _same<T>(List<T> a, List<T> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}
