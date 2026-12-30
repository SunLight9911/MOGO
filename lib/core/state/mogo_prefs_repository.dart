import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'mogo_memory_repository.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// [MogoRepository] backed by shared_preferences.
///
/// A missing key is filled with the same defaults as
/// [MogoMemoryRepository.seeded]. Favorites start empty. A present empty
/// list stays empty.
/// Invalid JSON is replaced with those defaults so a damaged install
/// still opens.
class MogoPrefsRepository implements MogoRepository {
  MogoPrefsRepository(this._prefs);

  static const favoritesKey = 'mogo.favorites';
  static const groceryKey = 'mogo.grocery';
  static const pantryKey = 'mogo.pantry';
  static const preferencesKey = 'mogo.preferences';
  static const onboardingSeenKey = 'mogo.onboarding_seen';
  static const mealPlanKey = 'mogo.meal_plan';
  static const schemaVersionKey = 'mogo.schema_version';
  static const schemaVersion = 1;

  final SharedPreferences _prefs;

  static Future<MogoPrefsRepository> open() async {
    final prefs = await SharedPreferences.getInstance();
    final repository = MogoPrefsRepository(prefs);
    await repository._ensureSchema();
    return repository;
  }

  MogoMemoryRepository? _defaults;

  MogoMemoryRepository get _seed => _defaults ??= MogoMemoryRepository.seeded();

  Future<void> _ensureSchema() async {
    if (!_prefs.containsKey(schemaVersionKey)) {
      await _prefs.setInt(schemaVersionKey, schemaVersion);
      return;
    }
    try {
      if (_prefs.getInt(schemaVersionKey) == null) {
        await _prefs.setInt(schemaVersionKey, schemaVersion);
      }
    } catch (_) {
      await _prefs.setInt(schemaVersionKey, schemaVersion);
    }
  }

  @override
  Future<Set<String>> loadFavorites() async {
    if (!_prefs.containsKey(favoritesKey)) {
      final seeded = await _seed.loadFavorites();
      await saveFavorites(seeded);
      return seeded;
    }
    final decoded = _readJson(favoritesKey);
    if (decoded is! List) {
      final seeded = await _seed.loadFavorites();
      await saveFavorites(seeded);
      return seeded;
    }
    return <String>{
      for (final id in decoded)
        if (id is String && id.isNotEmpty) id,
    };
  }

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    await _prefs.setString(favoritesKey, jsonEncode(ids.toList()));
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() async {
    if (!_prefs.containsKey(groceryKey)) {
      final seeded = mogoCanonicalGrocery(await _seed.loadGrocery());
      await saveGrocery(seeded);
      return seeded;
    }
    final decoded = _readJson(groceryKey);
    if (decoded is! List) {
      final seeded = mogoCanonicalGrocery(await _seed.loadGrocery());
      await saveGrocery(seeded);
      return seeded;
    }
    return mogoCanonicalGrocery(<MogoGroceryItem>[
      for (final item in decoded) ..._groceryItem(item),
    ]);
  }

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) async {
    final canonical = mogoCanonicalGrocery(items);
    await _prefs.setString(
      groceryKey,
      jsonEncode(<Object?>[
        for (final item in canonical)
          <String, Object?>{
            'id': item.id,
            'name': item.name,
            'note': item.note,
            'amount': item.amount,
            'checked': item.checked,
            'group': item.group,
            'ingredientName': item.ingredientName,
            'origin': item.origin,
            'planWeek': item.planWeek,
            'unit': item.unit,
          },
      ]),
    );
  }

  @override
  Future<List<MogoPantryItem>> loadPantry() async {
    if (!_prefs.containsKey(pantryKey)) {
      final seeded = mogoCanonicalPantry(await _seed.loadPantry());
      await savePantry(seeded);
      return seeded;
    }
    final decoded = _readJson(pantryKey);
    if (decoded is! List) {
      final seeded = mogoCanonicalPantry(await _seed.loadPantry());
      await savePantry(seeded);
      return seeded;
    }
    return mogoCanonicalPantry(<MogoPantryItem>[
      for (final item in decoded) ..._pantryItem(item),
    ]);
  }

  @override
  Future<void> savePantry(List<MogoPantryItem> items) async {
    final canonical = mogoCanonicalPantry(items);
    await _prefs.setString(
      pantryKey,
      jsonEncode(<Object?>[
        for (final item in canonical)
          <String, Object?>{
            'id': item.id,
            'name': item.name,
            'label': item.label,
            'detail': item.detail,
            'expiryLabel': item.expiryLabel,
          },
      ]),
    );
  }

  @override
  Future<MogoPreferences> loadPreferences() async {
    if (!_prefs.containsKey(preferencesKey)) {
      final seeded = await _seed.loadPreferences();
      await savePreferences(seeded);
      return seeded;
    }
    final decoded = _readJson(preferencesKey);
    final parsed = _preferences(decoded);
    if (parsed == null) {
      final seeded = await _seed.loadPreferences();
      await savePreferences(seeded);
      return seeded;
    }
    return parsed;
  }

  @override
  Future<void> savePreferences(MogoPreferences preferences) async {
    await _prefs.setString(
      preferencesKey,
      jsonEncode(<String, Object?>{
        'cuisineIndexes': preferences.cuisineIndexes,
        'dietIndexes': preferences.dietIndexes,
        'avoid': preferences.avoid,
        'timeIndex': preferences.timeIndex,
        'people': preferences.people,
      }),
    );
  }

  @override
  Future<bool> loadOnboardingSeen() async {
    if (!_prefs.containsKey(onboardingSeenKey)) {
      await saveOnboardingSeen(seen: false);
      return false;
    }
    try {
      return _prefs.getBool(onboardingSeenKey) ?? false;
    } catch (_) {
      await saveOnboardingSeen(seen: false);
      return false;
    }
  }

  @override
  Future<void> saveOnboardingSeen({required bool seen}) async {
    await _prefs.setBool(onboardingSeenKey, seen);
  }

  @override
  Future<MogoMealPlan> loadMealPlan(String weekStart) async {
    final decoded = _readJson(mealPlanKey);
    if (decoded is! Map) {
      return MogoMealPlan.empty(weekStart);
    }
    final map = decoded.map((key, value) => MapEntry(key.toString(), value));
    if (map['weekStart'] != weekStart) {
      return MogoMealPlan.empty(weekStart);
    }
    final slots = map['slots'];
    if (slots is! List) {
      return MogoMealPlan.empty(weekStart);
    }
    return MogoMealPlan(
      weekStart: weekStart,
      slots: <MogoMealSlot>[for (final slot in slots) ..._mealSlot(slot)],
    );
  }

  @override
  Future<void> saveMealPlan(MogoMealPlan plan) async {
    await _prefs.setString(
      mealPlanKey,
      jsonEncode(<String, Object?>{
        'weekStart': plan.weekStart,
        'slots': <Object?>[
          for (final slot in plan.slots)
            <String, Object?>{
              'id': slot.id,
              'date': slot.date,
              'meal': slot.meal,
              'time': slot.time,
              'recipeId': slot.recipeId,
              'note': slot.note,
            },
        ],
      }),
    );
  }

  /// Null when the stored value is missing, the wrong type, or not JSON.
  Object? _readJson(String key) {
    final String? raw;
    try {
      raw = _prefs.getString(key);
    } catch (_) {
      return null;
    }
    if (raw == null) {
      return null;
    }
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }
}

Iterable<MogoGroceryItem> _groceryItem(Object? raw) sync* {
  if (raw is! Map) {
    return;
  }
  final map = raw.map((key, value) => MapEntry(key.toString(), value));
  final id = map['id'];
  final name = map['name'];
  final note = map['note'];
  final amount = map['amount'];
  final checked = map['checked'];
  final group = map['group'];
  final ingredientName = map['ingredientName'];
  if (id is! String ||
      name is! String ||
      note is! String ||
      amount is! String ||
      checked is! bool ||
      group is! String ||
      ingredientName is! String) {
    return;
  }
  yield MogoGroceryItem(
    id: id,
    name: name,
    note: note,
    amount: amount,
    checked: checked,
    group: group,
    ingredientName: ingredientName,
    origin: map['origin'] is String ? map['origin']! as String : 'manual',
    planWeek: map['planWeek'] is String ? map['planWeek']! as String : null,
    unit: map['unit'] is String ? map['unit']! as String : null,
  );
}

Iterable<MogoPantryItem> _pantryItem(Object? raw) sync* {
  if (raw is! Map) {
    return;
  }
  final map = raw.map((key, value) => MapEntry(key.toString(), value));
  final id = map['id'];
  final name = map['name'];
  final label = map['label'];
  final detail = map['detail'];
  final expiry = map['expiryLabel'];
  if (id is! String ||
      name is! String ||
      label is! String ||
      detail is! String ||
      (expiry != null && expiry is! String)) {
    return;
  }
  yield MogoPantryItem(
    id: id,
    name: name,
    label: label,
    detail: detail,
    expiryLabel: expiry as String?,
  );
}

Iterable<MogoMealSlot> _mealSlot(Object? raw) sync* {
  if (raw is! Map) {
    return;
  }
  final map = raw.map((key, value) => MapEntry(key.toString(), value));
  final id = map['id'];
  final date = map['date'];
  final meal = map['meal'];
  final time = map['time'];
  final recipeId = map['recipeId'];
  final note = map['note'];
  if (id is! String ||
      date is! String ||
      meal is! String ||
      time is! String ||
      recipeId is! String ||
      (note != null && note is! String)) {
    return;
  }
  yield MogoMealSlot(
    id: id,
    date: date,
    meal: meal,
    time: time,
    recipeId: recipeId,
    note: note as String?,
  );
}

MogoPreferences? _preferences(Object? raw) {
  if (raw is! Map) {
    return null;
  }
  final map = raw.map((key, value) => MapEntry(key.toString(), value));
  try {
    return MogoPreferences(
      cuisineIndexes:
          _intList(map['cuisineIndexes']) ??
          MogoPreferences.defaults.cuisineIndexes,
      dietIndexes:
          _intList(map['dietIndexes']) ?? MogoPreferences.defaults.dietIndexes,
      avoid: _stringList(map['avoid']) ?? MogoPreferences.defaults.avoid,
      timeIndex:
          _optionalInt(map['timeIndex']) ?? MogoPreferences.defaults.timeIndex,
      people: _optionalInt(map['people']) ?? MogoPreferences.defaults.people,
    );
  } on FormatException {
    return null;
  }
}

List<int>? _intList(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is! List || raw.any((item) => item is! int)) {
    throw const FormatException('Expected a list of integers.');
  }
  return <int>[for (final item in raw) item as int];
}

List<String>? _stringList(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is! List || raw.any((item) => item is! String)) {
    throw const FormatException('Expected a list of strings.');
  }
  return <String>[for (final item in raw) item as String];
}

int? _optionalInt(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is! int) {
    throw const FormatException('Expected an integer.');
  }
  return raw;
}
