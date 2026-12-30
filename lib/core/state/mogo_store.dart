import 'dart:async';

import 'package:flutter/material.dart';

import '../../features/catalog/mogo_recipe.dart';
import '../../features/recipe/mogo_amount_label.dart';
import '../api/mogo_api_limits.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// Salt, water, and oil do not count toward the 75% pantry rule.
const Set<String> mogoPantryStaples = <String>{
  'давс',
  'ус',
  'ургамлын тос',
  'оливын тос',
};

/// How much of a recipe the pantry can cover, staples excluded.
class MogoPantryCoverage {
  const MogoPantryCoverage({required this.matched, required this.considered});

  final int matched;
  final int considered;

  double get ratio => considered == 0 ? 0 : matched / considered;

  bool get isReady => considered > 0 && ratio >= MogoStore.readyThreshold;
}

/// App state for recipes and the signed-in cook's lists.
///
/// The recipe catalog is passed in and is not saved. Favorites, grocery,
/// pantry, preferences, and [onboardingSeen] are loaded from [repository]
/// and saved back through that same interface. Unknown favorite ids are
/// ignored. The onboarding screen still decides when to show itself;
/// [markOnboardingSeen] is the hook a later flow can call.
class MogoStore extends ChangeNotifier {
  MogoStore._({
    required this._repository,
    required List<MogoRecipe> recipes,
    required this._favorites,
    required List<MogoGroceryItem> grocery,
    required List<MogoPantryItem> pantry,
    required this._preferences,
    required this._onboardingSeen,
    required this._mealPlan,
  }) : _recipes = List<MogoRecipe>.unmodifiable(recipes),
       _recipeIds = <String>{for (final recipe in recipes) recipe.id},
       _grocery = grocery,
       _pantry = pantry,
       _grocerySerial = grocery.length,
       _pantrySerial = pantry.length;

  /// A recipe is ready when the pantry covers at least this share of its
  /// ingredients, after salt, water, and oil are ignored.
  static const double readyThreshold = 0.75;

  static Future<MogoStore> open({
    required MogoRepository repository,
    required List<MogoRecipe> recipes,
  }) async {
    if (recipes.isEmpty) {
      throw ArgumentError.value(recipes, 'recipes', 'Recipe catalog is empty.');
    }
    final ids = <String>{for (final recipe in recipes) recipe.id};
    final loadedFavorites = await repository.loadFavorites();
    return MogoStore._(
      repository: repository,
      recipes: recipes,
      favorites: <String>{
        for (final id in loadedFavorites)
          if (ids.contains(id)) id,
      },
      grocery: mogoCanonicalGrocery(await repository.loadGrocery()),
      pantry: mogoCanonicalPantry(await repository.loadPantry()),
      preferences: await repository.loadPreferences(),
      onboardingSeen: await repository.loadOnboardingSeen(),
      mealPlan: await repository.loadMealPlan(_currentWeekStart()),
    );
  }

  static String _currentWeekStart() {
    final now = DateTime.now();
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final month = monday.month.toString().padLeft(2, '0');
    final day = monday.day.toString().padLeft(2, '0');
    return '${monday.year}-$month-$day';
  }

  final MogoRepository _repository;
  final List<MogoRecipe> _recipes;
  final Set<String> _recipeIds;
  final Set<String> _favorites;
  final List<MogoGroceryItem> _grocery;
  final List<MogoPantryItem> _pantry;
  MogoPreferences _preferences;
  bool _onboardingSeen;
  MogoMealPlan _mealPlan;
  int _grocerySerial;
  int _pantrySerial;

  /// Favorite saves run one after another. Each save reads [_favorites]
  /// when it starts, so a toggle of another recipe is not lost.
  Future<void> _favoriteQueue = Future<void>.value();
  Future<void> _listQueue = Future<void>.value();

  List<MogoRecipe> get recipes => _recipes;

  MogoRecipe? tryRecipeById(String id) {
    for (final recipe in _recipes) {
      if (recipe.id == id) {
        return recipe;
      }
    }
    return null;
  }

  /// Throws if [id] is not in the catalog. Unknown ids are not swapped
  /// for another recipe.
  MogoRecipe recipeById(String id) {
    final recipe = tryRecipeById(id);
    if (recipe == null) {
      throw ArgumentError.value(id, 'id', 'Unknown recipe.');
    }
    return recipe;
  }

  Set<String> get favorites => Set<String>.unmodifiable(_favorites);

  bool isFavorite(String id) => _favorites.contains(id);

  /// Adds [id] when it is missing, or removes it when it is already saved.
  /// Ids that are not in the catalog are ignored.
  ///
  /// Saves are queued store-wide. Each one copies [_favorites] when it
  /// starts, not when it was scheduled, then writes that full set. A failed
  /// save leaves memory unchanged and the queue continues.
  Future<void> toggleFavorite(String id) {
    if (!_recipeIds.contains(id)) {
      return Future<void>.value();
    }
    final gate = Completer<void>();
    _favoriteQueue = _favoriteQueue.then((_) async {
      final next = Set<String>.of(_favorites);
      if (!next.add(id)) {
        next.remove(id);
      }
      try {
        await _repository.saveFavorites(next);
      } catch (error, stackTrace) {
        if (!gate.isCompleted) {
          gate.completeError(error, stackTrace);
        }
        return;
      }
      _favorites
        ..clear()
        ..addAll(next);
      notifyListeners();
      if (!gate.isCompleted) {
        gate.complete();
      }
    });
    return gate.future;
  }

  List<MogoGroceryItem> get grocery =>
      List<MogoGroceryItem>.unmodifiable(_grocery);

  Future<void> setGroceryChecked(int index, {required bool checked}) {
    return _enqueueList(() async {
      if (index < 0 || index >= _grocery.length) {
        return;
      }
      if (_grocery[index].checked == checked) {
        return;
      }
      final next = List<MogoGroceryItem>.of(_grocery);
      next[index] = next[index].copyWith(checked: checked);
      await _repository.saveGrocery(next);
      await _adoptGrocery();
      notifyListeners();
    });
  }

  /// Clears every check. Rows stay on the list.
  Future<void> uncheckAllGrocery() {
    return _enqueueList(() async {
      if (!_grocery.any((item) => item.checked)) {
        return;
      }
      final next = <MogoGroceryItem>[
        for (final item in _grocery) item.copyWith(checked: false),
      ];
      await _repository.saveGrocery(next);
      await _adoptGrocery();
      notifyListeners();
    });
  }

  /// Appends ingredients that are not already on the list.
  /// Returns how many rows were added.
  Future<int> addIngredientsToGrocery(
    List<MogoIngredient> ingredients, {
    required double factor,
  }) {
    return _enqueueList(() async {
      final present = <String>{
        for (final item in _grocery)
          if (item.origin != 'meal-plan')
            mogoCanonicalName(item.ingredientName),
      };
      final next = List<MogoGroceryItem>.of(_grocery);
      var serial = _grocerySerial;
      var added = 0;
      for (final ingredient in ingredients) {
        final key = mogoCanonicalName(ingredient.name);
        if (key.isEmpty || !present.add(key)) {
          continue;
        }
        next.add(
          MogoGroceryItem(
            id: 'grocery-added-${serial++}',
            name: ingredient.label,
            note: ingredient.note,
            amount: MogoAmountLabel.line(
              ingredient.amount * factor,
              ingredient.unit,
              name: key,
            ),
            checked: false,
            group: 'Жороос',
            ingredientName: key,
            origin: 'manual',
          ),
        );
        added++;
      }
      if (added == 0) {
        return 0;
      }
      await _repository.saveGrocery(next);
      await _adoptGrocery();
      _grocerySerial = serial;
      notifyListeners();
      return added;
    });
  }

  List<MogoPantryItem> get pantry => List<MogoPantryItem>.unmodifiable(_pantry);

  bool pantryHas(String name) {
    final canonical = mogoCanonicalName(name);
    for (final item in _pantry) {
      if (item.name == canonical) {
        return true;
      }
    }
    return false;
  }

  /// Adds a row unless [name] is blank or already stored.
  /// Returns whether the pantry grew.
  Future<bool> addPantryItem({
    required String name,
    required String label,
    required String detail,
    String? expiryLabel,
  }) {
    return _enqueueList(() async {
      final canonical = mogoCanonicalName(name);
      if (canonical.isEmpty || pantryHas(canonical)) {
        return false;
      }
      final item = MogoPantryItem(
        id: 'pantry-$_pantrySerial',
        name: canonical,
        label: label.trim(),
        detail: detail,
        expiryLabel: expiryLabel,
      );
      if (mogoPantryWriteError(item) != null) {
        return false;
      }
      final next = List<MogoPantryItem>.of(_pantry)..add(item);
      await _repository.savePantry(next);
      await _adoptPantry();
      _pantrySerial++;
      notifyListeners();
      return true;
    });
  }

  Future<void> removePantryIngredient(String name) {
    return _enqueueList(() async {
      final canonical = mogoCanonicalName(name);
      final next = <MogoPantryItem>[
        for (final item in _pantry)
          if (item.name != canonical) item,
      ];
      if (next.length == _pantry.length) {
        return;
      }
      await _repository.savePantry(next);
      await _adoptPantry();
      notifyListeners();
    });
  }

  Future<T> _enqueueList<T>(Future<T> Function() action) {
    final gate = Completer<T>();
    _listQueue = _listQueue.then((_) async {
      try {
        gate.complete(await action());
      } catch (error, stackTrace) {
        gate.completeError(error, stackTrace);
      }
    });
    return gate.future;
  }

  MogoPantryCoverage pantryCoverage(String recipeId) {
    final recipe = recipeById(recipeId);
    var matched = 0;
    var considered = 0;
    for (final ingredient in recipe.ingredients) {
      if (mogoPantryStaples.contains(ingredient.name)) {
        continue;
      }
      considered++;
      if (pantryHas(ingredient.name)) {
        matched++;
      }
    }
    return MogoPantryCoverage(matched: matched, considered: considered);
  }

  bool isReady(String recipeId) => pantryCoverage(recipeId).isReady;

  /// Ready recipes, highest pantry coverage first.
  List<MogoRecipe> readyRecipes() {
    final ready = <MogoRecipe>[
      for (final recipe in _recipes)
        if (isReady(recipe.id)) recipe,
    ];
    ready.sort((a, b) {
      final byRatio = pantryCoverage(b.id).ratio
          .compareTo(pantryCoverage(a.id).ratio);
      if (byRatio != 0) {
        return byRatio;
      }
      return a.title.compareTo(b.title);
    });
    return ready;
  }

  MogoPreferences get preferences => _preferences;

  Future<bool> replacePreferences(MogoPreferences preferences) async {
    if (mogoPreferencesWriteError(preferences) != null) {
      return false;
    }
    if (preferences == _preferences) {
      return true;
    }
    await _repository.savePreferences(preferences);
    _preferences = preferences;
    notifyListeners();
    return true;
  }

  MogoMealPlan get mealPlan => _mealPlan;

  Future<void> replaceMealPlan(MogoMealPlan plan) async {
    await _repository.saveMealPlan(plan);
    _mealPlan = await _repository.loadMealPlan(plan.weekStart);
    notifyListeners();
  }

  /// Reloads every collection from [repository]. Used after login or logout.
  Future<void> reload() async {
    final ids = _recipeIds;
    final loadedFavorites = await _repository.loadFavorites();
    _favorites
      ..clear()
      ..addAll(<String>{
        for (final id in loadedFavorites)
          if (ids.contains(id)) id,
      });
    await _adoptGrocery();
    await _adoptPantry();
    _preferences = await _repository.loadPreferences();
    _onboardingSeen = await _repository.loadOnboardingSeen();
    _mealPlan = await _repository.loadMealPlan(_currentWeekStart());
    notifyListeners();
  }

  Future<void> _adoptGrocery() async {
    final stored = mogoCanonicalGrocery(await _repository.loadGrocery());
    _grocery
      ..clear()
      ..addAll(stored);
  }

  Future<void> _adoptPantry() async {
    final stored = mogoCanonicalPantry(await _repository.loadPantry());
    _pantry
      ..clear()
      ..addAll(stored);
  }

  bool get onboardingSeen => _onboardingSeen;

  Future<void> markOnboardingSeen() async {
    if (_onboardingSeen) {
      return;
    }
    await _repository.saveOnboardingSeen(seen: true);
    _onboardingSeen = true;
    notifyListeners();
  }
}

/// Provides [MogoStore] to the tree.
class MogoStoreScope extends InheritedNotifier<MogoStore> {
  const MogoStoreScope({
    required MogoStore store,
    required super.child,
    super.key,
  }) : super(notifier: store);

  static MogoStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MogoStoreScope>();
    assert(scope != null, 'MogoStoreScope is missing above this widget.');
    return scope!.notifier!;
  }

  /// Reads the store without registering a dependency.
  /// Safe from [State.initState].
  static MogoStore read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<MogoStoreScope>();
    assert(scope != null, 'MogoStoreScope is missing above this widget.');
    return scope!.notifier!;
  }
}
