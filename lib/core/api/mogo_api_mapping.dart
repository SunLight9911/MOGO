import '../state/mogo_user_state.dart';
import 'mogo_api_models.dart';

/// Preference-screen labels, in the same order as the indexes stored locally.
const List<String> mogoCuisineLabels = <String>[
  'Монгол уламжлалт',
  'Итали & Газар дундын',
  'Ази',
  'Франц & Европ',
  'Мексик & Латин',
  'Энэтхэг',
];

const List<String> mogoDietLabels = <String>[
  'Тэнцвэртэй эрүүл хоол',
  'Өндөр уураг',
  'Бага нүүрс ус',
  'Цагаан хоолтон',
  'Кето',
];

const List<String> mogoCookTimeLabels = <String>[
  '15–20 мин',
  '30–45 мин',
  '60+ мин',
];

const List<String> mogoPantryUnits = <String>[
  'г',
  'кг',
  'мл',
  'л',
  'ш',
  'боодол',
];

const List<String> mogoPantryPlaces = <String>['Хөргөгч', 'Хөлдөөгч', 'Шүүгээ'];

final RegExp mogoUuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

bool mogoIsUuid(String value) => mogoUuidPattern.hasMatch(value);

/// Monday of the week that contains [now], as `YYYY-MM-DD`.
String mogoWeekStart([DateTime? now]) {
  final day = now ?? DateTime.now();
  final monday = DateTime(
    day.year,
    day.month,
    day.day,
  ).subtract(Duration(days: day.weekday - 1));
  final month = monday.month.toString().padLeft(2, '0');
  final date = monday.day.toString().padLeft(2, '0');
  return '${monday.year}-$month-$date';
}

MogoGroceryItem groceryFromRemote(MogoRemoteGroceryItem item) {
  return MogoGroceryItem(
    id: item.id,
    name: item.name,
    note: item.note,
    amount: item.amount,
    checked: item.checked,
    group: item.group,
    ingredientName: mogoCanonicalName(item.ingredientName ?? item.name),
    origin: item.origin,
    planWeek: item.planWeek,
    unit: item.unit ?? groceryUnitFromAmount(item.amount),
  );
}

Map<String, Object?> groceryWriteBody(MogoGroceryItem item) {
  final unit = groceryUnitFromAmount(item.amount);
  return <String, Object?>{
    'name': item.name,
    'note': item.note,
    'amount': item.amount.isEmpty ? '1' : item.amount,
    'checked': item.checked,
    'group': item.group.isEmpty ? 'Бусад' : item.group,
    if (item.ingredientName.isNotEmpty) 'ingredientName': item.ingredientName,
    'unit': ?unit,
  };
}

String? groceryUnitFromAmount(String amount) {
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

MogoPantryItem pantryFromRemote(MogoRemotePantryItem item) {
  final detail = item.note.trim().isNotEmpty
      ? item.note
      : '${_trimAmount(item.amount)} ${item.unit} · ${item.place}';
  return MogoPantryItem(
    id: item.id,
    name: mogoCanonicalName(item.name),
    label: item.label,
    detail: detail,
    expiryLabel: item.expiresAt,
  );
}

Map<String, Object?> pantryWriteBody(MogoPantryItem item) {
  // Amount, unit, and place live in `detail`. A number in the name
  // (for example «Гурил 200000») must not become the quantity.
  final parsed = parsePantryDetail(item.detail);
  return <String, Object?>{
    'name': item.name,
    'label': item.label.isEmpty ? item.name : item.label,
    'amount': parsed.amount,
    'unit': parsed.unit,
    'note': item.detail,
    'category': _pantryCategory('${item.label} ${item.name} ${item.detail}'),
    'place': parsed.place,
    if (item.expiryLabel != null &&
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(item.expiryLabel!))
      'expiresAt': item.expiryLabel,
  };
}

class MogoParsedPantryDetail {
  const MogoParsedPantryDetail({
    required this.amount,
    required this.unit,
    required this.category,
    required this.place,
  });

  final double amount;
  final String unit;
  final String category;
  final String place;
}

MogoParsedPantryDetail parsePantryDetail(String detail) {
  final amountMatch = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(detail);
  final amount = amountMatch == null
      ? 0.0
      : double.parse(amountMatch.group(1)!.replaceAll(',', '.'));
  return MogoParsedPantryDetail(
    amount: amount,
    unit: _pantryUnit(detail),
    category: _pantryCategory(detail),
    place: _pantryPlace(detail),
  );
}

String _pantryUnit(String detail) {
  final lower = detail.toLowerCase();
  if (RegExp(r'(^|[^а-яөүё])кг([^а-яөүё]|$)').hasMatch(lower)) {
    return 'кг';
  }
  if (lower.contains('мл')) {
    return 'мл';
  }
  if (RegExp(r'(^|[^а-яөүё])л([^а-яөүё]|$)').hasMatch(lower) ||
      lower.contains(' литр')) {
    return 'л';
  }
  if (lower.contains('боодол') || lower.contains('багц')) {
    return 'боодол';
  }
  if (lower.contains('ширхэг') ||
      lower.contains('хумс') ||
      RegExp(r'(^|[^а-яөүё])ш([^а-яөүё]|$)').hasMatch(lower)) {
    return 'ш';
  }
  if (lower.contains('грамм') ||
      RegExp(r'(^|[^а-яөүё])г([^а-яөүё]|$)').hasMatch(lower)) {
    return 'г';
  }
  return 'г';
}

String _pantryPlace(String detail) {
  for (final place in mogoPantryPlaces) {
    if (detail.contains(place)) {
      return place;
    }
  }
  return 'Хөргөгч';
}

String _pantryCategory(String detail) {
  final lower = detail.toLowerCase();
  if (lower.contains('мах') ||
      lower.contains('тахиа') ||
      lower.contains('уураг')) {
    return 'Мах, уураг';
  }
  if (lower.contains('сүү') ||
      lower.contains('өндөг') ||
      lower.contains('цөцгий') ||
      lower.contains('бяслаг')) {
    return 'Сүү, өндөг';
  }
  if (lower.contains('ногоо') ||
      lower.contains('жимс') ||
      lower.contains('сонгино') ||
      lower.contains('сармис') ||
      lower.contains('бууцай')) {
    return 'Ногоо, жимс';
  }
  return 'Үр тариа';
}

MogoRemotePreferences preferencesToRemote(MogoPreferences preferences) {
  return MogoRemotePreferences(
    cuisines: <String>[
      for (final index in preferences.cuisineIndexes)
        if (index >= 0 && index < mogoCuisineLabels.length)
          mogoCuisineLabels[index],
    ],
    diets: <String>[
      for (final index in preferences.dietIndexes)
        if (index >= 0 && index < mogoDietLabels.length) mogoDietLabels[index],
    ],
    avoid: List<String>.of(preferences.avoid),
    cookTime:
        preferences.timeIndex >= 0 &&
            preferences.timeIndex < mogoCookTimeLabels.length
        ? mogoCookTimeLabels[preferences.timeIndex]
        : null,
    servings: preferences.people.clamp(1, 10),
  );
}

MogoPreferences preferencesFromRemote(MogoRemotePreferences remote) {
  return MogoPreferences(
    cuisineIndexes: <int>[
      for (var i = 0; i < mogoCuisineLabels.length; i++)
        if (remote.cuisines.contains(mogoCuisineLabels[i])) i,
    ],
    dietIndexes: <int>[
      for (var i = 0; i < mogoDietLabels.length; i++)
        if (remote.diets.contains(mogoDietLabels[i])) i,
    ],
    avoid: remote.avoid,
    timeIndex: remote.cookTime == null
        ? 0
        : mogoCookTimeLabels.indexOf(remote.cookTime!).clamp(0, 2),
    people: remote.servings.clamp(1, 10),
  );
}

MogoRemotePreferences mergePreferences(
  MogoPreferences local,
  MogoRemotePreferences remote,
) {
  final localRemote = preferencesToRemote(local);
  final remoteIsDefault =
      remote.cuisines.isEmpty &&
      remote.diets.isEmpty &&
      remote.avoid.isEmpty &&
      remote.cookTime == null &&
      remote.servings == 2;
  if (remoteIsDefault) {
    return localRemote;
  }
  return MogoRemotePreferences(
    cuisines: _unique(<String>[...remote.cuisines, ...localRemote.cuisines]),
    diets: _unique(<String>[...remote.diets, ...localRemote.diets]),
    avoid: _unique(<String>[...remote.avoid, ...localRemote.avoid]),
    cookTime: remote.cookTime ?? localRemote.cookTime,
    servings: remote.servings,
  );
}

MogoMealPlan mealPlanFromRemote(MogoRemoteMealPlan remote) {
  return MogoMealPlan(
    weekStart: remote.weekStart,
    slots: <MogoMealSlot>[
      for (final day in remote.days)
        for (final slot in day.slots)
          MogoMealSlot(
            id: slot.id,
            date: slot.date,
            meal: slot.meal,
            time: slot.time,
            recipeId: slot.recipeId,
            note: slot.note,
          ),
    ],
  );
}

Map<String, Object?> mealPlanWriteBody(MogoMealPlan plan) {
  final start = DateTime.parse(plan.weekStart);
  return <String, Object?>{
    'days': <Map<String, Object?>>[
      for (var i = 0; i < 7; i++)
        <String, Object?>{
          'date': _isoDate(start.add(Duration(days: i))),
          'slots': <Map<String, Object?>>[
            for (final slot in plan.slots)
              if (slot.date == _isoDate(start.add(Duration(days: i))))
                <String, Object?>{
                  'date': slot.date,
                  'meal': slot.meal,
                  'time': slot.time,
                  'recipeId': slot.recipeId,
                  if (slot.note != null) 'note': slot.note,
                },
          ],
        },
    ],
  };
}

String _isoDate(DateTime day) {
  final month = day.month.toString().padLeft(2, '0');
  final date = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$date';
}

String _trimAmount(double amount) {
  if (amount == amount.roundToDouble()) {
    return amount.round().toString();
  }
  return amount.toString();
}

List<String> _unique(List<String> values) {
  final seen = <String>{};
  return <String>[
    for (final value in values)
      if (value.isNotEmpty && seen.add(value)) value,
  ];
}
