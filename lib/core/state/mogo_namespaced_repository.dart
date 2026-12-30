import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../api/mogo_api_mapping.dart';
import 'mogo_memory_repository.dart';
import 'mogo_prefs_repository.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// Prefs storage split into `guest` and `user:<id>` namespaces.
///
/// Local-only builds keep using [MogoPrefsRepository] and its original keys.
/// API builds copy those keys into the guest namespace once, then read and
/// write only the active owner.
class MogoNamespacedRepository implements MogoRepository {
  MogoNamespacedRepository(this._prefs, {this._owner = guestOwner});

  static const guestOwner = 'guest';
  static const migratedKey = 'mogo.ns.migrated';

  final SharedPreferences _prefs;
  String _owner;

  String get owner => _owner;

  static String userOwner(String userId) => 'user:$userId';

  void activate(String owner) {
    _owner = owner;
  }

  /// Copies legacy [MogoPrefsRepository] keys into [userId] or guest, once.
  ///
  /// A restored session owns the upgrade copy. Logged-out installs keep it
  /// in the guest namespace. Any legacy key is enough to start the copy.
  Future<void> migrateLegacyData({String? userId}) async {
    if (_prefs.getBool(migratedKey) == true) {
      return;
    }
    final previous = _owner;
    _owner = userId == null || userId.isEmpty ? guestOwner : userOwner(userId);
    if (_hasLegacyData() && !_prefs.containsKey(_key('favorites'))) {
      await _copyLegacy();
    }
    _owner = previous;
    await _prefs.setBool(migratedKey, true);
  }

  /// Seeds each missing guest collection from [source].
  Future<void> seedGuestFrom(MogoRepository source) async {
    final previous = _owner;
    _owner = guestOwner;
    if (!_prefs.containsKey(_key('favorites'))) {
      await saveFavorites(await source.loadFavorites());
    }
    if (!_prefs.containsKey(_key('grocery'))) {
      await saveGrocery(await source.loadGrocery());
    }
    if (!_prefs.containsKey(_key('pantry'))) {
      await savePantry(await source.loadPantry());
    }
    if (!_prefs.containsKey(_key('preferences'))) {
      await savePreferences(await source.loadPreferences());
    }
    if (!_prefs.containsKey(_key('mealPlan'))) {
      await saveMealPlan(await source.loadMealPlan(mogoWeekStart()));
    }
    _owner = previous;
  }

  /// Drops every guest list after it has been merged into an account.
  Future<void> clearGuest() async {
    final guest = view(guestOwner);
    await guest.saveFavorites(<String>{});
    await guest.saveGrocery(const <MogoGroceryItem>[]);
    await guest.savePantry(const <MogoPantryItem>[]);
    await guest.savePreferences(MogoPreferences.defaults);
    await guest.saveMealPlan(MogoMealPlan.empty(mogoWeekStart()));
  }

  /// Removes one account's namespace. Queue keys are cleared by the caller.
  Future<void> clearUser(String userId) async {
    final prefix = 'mogo.ns.${userOwner(userId)}.';
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(prefix)) {
        await _prefs.remove(key);
      }
    }
  }

  bool _hasLegacyData() {
    return _prefs.containsKey(MogoPrefsRepository.favoritesKey) ||
        _prefs.containsKey(MogoPrefsRepository.groceryKey) ||
        _prefs.containsKey(MogoPrefsRepository.pantryKey) ||
        _prefs.containsKey(MogoPrefsRepository.preferencesKey) ||
        _prefs.containsKey(MogoPrefsRepository.mealPlanKey);
  }

  MogoNamespacedRepository view(String owner) {
    return MogoNamespacedRepository(_prefs, owner: owner);
  }

  String _key(String name) => 'mogo.ns.$_owner.$name';

  Future<void> _copyLegacy() async {
    Future<void> copy(String from, String name) async {
      final value = _prefs.getString(from);
      if (value != null) {
        await _prefs.setString(_key(name), value);
      }
    }

    await copy(MogoPrefsRepository.favoritesKey, 'favorites');
    await copy(MogoPrefsRepository.groceryKey, 'grocery');
    await copy(MogoPrefsRepository.pantryKey, 'pantry');
    await copy(MogoPrefsRepository.preferencesKey, 'preferences');
    await copy(MogoPrefsRepository.mealPlanKey, 'mealPlan');
  }

  @override
  Future<Set<String>> loadFavorites() async {
    if (!_prefs.containsKey(_key('favorites'))) {
      if (_owner == guestOwner) {
        final seeded = await MogoMemoryRepository.seeded().loadFavorites();
        await saveFavorites(seeded);
        return seeded;
      }
      return <String>{};
    }
    final decoded = _readJson(_key('favorites'));
    if (decoded is! List) {
      return <String>{};
    }
    return <String>{
      for (final id in decoded)
        if (id is String && id.isNotEmpty) id,
    };
  }

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    await _prefs.setString(_key('favorites'), jsonEncode(ids.toList()));
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() async {
    if (!_prefs.containsKey(_key('grocery'))) {
      if (_owner == guestOwner) {
        final seeded = mogoCanonicalGrocery(
          await MogoMemoryRepository.seeded().loadGrocery(),
        );
        await saveGrocery(seeded);
        return seeded;
      }
      return const <MogoGroceryItem>[];
    }
    final decoded = _readJson(_key('grocery'));
    if (decoded is! List) {
      return const <MogoGroceryItem>[];
    }
    return mogoCanonicalGrocery(<MogoGroceryItem>[
      for (final item in decoded) ..._groceryItem(item),
    ]);
  }

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) async {
    final canonical = mogoCanonicalGrocery(items);
    await _prefs.setString(
      _key('grocery'),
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
    if (!_prefs.containsKey(_key('pantry'))) {
      if (_owner == guestOwner) {
        final seeded = mogoCanonicalPantry(
          await MogoMemoryRepository.seeded().loadPantry(),
        );
        await savePantry(seeded);
        return seeded;
      }
      return const <MogoPantryItem>[];
    }
    final decoded = _readJson(_key('pantry'));
    if (decoded is! List) {
      return const <MogoPantryItem>[];
    }
    return mogoCanonicalPantry(<MogoPantryItem>[
      for (final item in decoded) ..._pantryItem(item),
    ]);
  }

  @override
  Future<void> savePantry(List<MogoPantryItem> items) async {
    final canonical = mogoCanonicalPantry(items);
    await _prefs.setString(
      _key('pantry'),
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
    if (!_prefs.containsKey(_key('preferences'))) {
      return MogoPreferences.defaults;
    }
    return _preferences(_readJson(_key('preferences'))) ??
        MogoPreferences.defaults;
  }

  @override
  Future<void> savePreferences(MogoPreferences preferences) async {
    await _prefs.setString(
      _key('preferences'),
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
    return _prefs.getBool(MogoPrefsRepository.onboardingSeenKey) ?? false;
  }

  @override
  Future<void> saveOnboardingSeen({required bool seen}) async {
    await _prefs.setBool(MogoPrefsRepository.onboardingSeenKey, seen);
  }

  @override
  Future<MogoMealPlan> loadMealPlan(String weekStart) async {
    final decoded = _readJson(_key('mealPlan'));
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
      slots: <MogoMealSlot>[
        for (final slot in slots)
          if (slot is Map)
            MogoMealSlot(
              id: '${slot['id']}',
              date: '${slot['date']}',
              meal: '${slot['meal']}',
              time: '${slot['time']}',
              recipeId: '${slot['recipeId']}',
              note: slot['note'] as String?,
            ),
      ],
    );
  }

  @override
  Future<void> saveMealPlan(MogoMealPlan plan) async {
    await _prefs.setString(
      _key('mealPlan'),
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

  Object? _readJson(String key) {
    final raw = _prefs.getString(key);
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
  final id = raw['id'];
  final name = raw['name'];
  final note = raw['note'];
  final amount = raw['amount'];
  final checked = raw['checked'];
  final group = raw['group'];
  final ingredientName = raw['ingredientName'];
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
    origin: raw['origin'] is String ? raw['origin']! as String : 'manual',
    planWeek: raw['planWeek'] is String ? raw['planWeek']! as String : null,
    unit: raw['unit'] is String ? raw['unit']! as String : null,
  );
}

Iterable<MogoPantryItem> _pantryItem(Object? raw) sync* {
  if (raw is! Map) {
    return;
  }
  final id = raw['id'];
  final name = raw['name'];
  final label = raw['label'];
  final detail = raw['detail'];
  final expiry = raw['expiryLabel'];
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

MogoPreferences? _preferences(Object? raw) {
  if (raw is! Map) {
    return null;
  }
  try {
    return MogoPreferences(
      cuisineIndexes: <int>[
        for (final item
            in (raw['cuisineIndexes'] as List? ?? const <Object?>[]))
          if (item is int) item,
      ],
      dietIndexes: <int>[
        for (final item in (raw['dietIndexes'] as List? ?? const <Object?>[]))
          if (item is int) item,
      ],
      avoid: <String>[
        for (final item in (raw['avoid'] as List? ?? const <Object?>[]))
          if (item is String) item,
      ],
      timeIndex: raw['timeIndex'] is int ? raw['timeIndex']! as int : 0,
      people: raw['people'] is int ? raw['people']! as int : 2,
    );
  } catch (_) {
    return null;
  }
}
