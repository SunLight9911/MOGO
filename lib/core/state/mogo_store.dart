import 'package:flutter/material.dart';

import '../../features/catalog/mogo_recipe.dart';
import '../../features/recipe/mogo_amount_label.dart';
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
      grocery: List<MogoGroceryItem>.of(await repository.loadGrocery()),
      pantry: List<MogoPantryItem>.of(await repository.loadPantry()),
      preferences: await repository.loadPreferences(),
      onboardingSeen: await repository.loadOnboardingSeen(),
    );
  }

  final MogoRepository _repository;
  final List<MogoRecipe> _recipes;
  final Set<String> _recipeIds;
  final Set<String> _favorites;
  final List<MogoGroceryItem> _grocery;
  final List<MogoPantryItem> _pantry;
  MogoPreferences _preferences;
  bool _onboardingSeen;
  int _grocerySerial;
  int _pantrySerial;

  List<MogoRecipe> get recipes => _recipes;

  MogoRecipe recipeById(String id) {
    for (final recipe in _recipes) {
      if (recipe.id == id) {
        return recipe;
      }
    }
    return _recipes.first;
  }

  Set<String> get favorites => Set<String>.unmodifiable(_favorites);

  bool isFavorite(String id) => _favorites.contains(id);

  /// Adds [id] when it is missing, or removes it when it is already saved.
  /// Ids that are not in the catalog are ignored.
  Future<void> toggleFavorite(String id) async {
    if (!_recipeIds.contains(id)) {
      return;
    }
    if (!_favorites.add(id)) {
      _favorites.remove(id);
    }
    await _repository.saveFavorites(Set<String>.of(_favorites));
    notifyListeners();
  }

  List<MogoGroceryItem> get grocery =>
      List<MogoGroceryItem>.unmodifiable(_grocery);

  Future<void> setGroceryChecked(int index, {required bool checked}) async {
    if (index < 0 || index >= _grocery.length) {
      return;
    }
    if (_grocery[index].checked == checked) {
      return;
    }
    _grocery[index] = _grocery[index].copyWith(checked: checked);
    await _repository.saveGrocery(List<MogoGroceryItem>.of(_grocery));
    notifyListeners();
  }

  /// Clears every check. Rows stay on the list.
  Future<void> uncheckAllGrocery() async {
    var changed = false;
    for (var i = 0; i < _grocery.length; i++) {
      if (_grocery[i].checked) {
        _grocery[i] = _grocery[i].copyWith(checked: false);
        changed = true;
      }
    }
    if (!changed) {
      return;
    }
    await _repository.saveGrocery(List<MogoGroceryItem>.of(_grocery));
    notifyListeners();
  }

  /// Appends ingredients that are not already on the list.
  /// Returns how many rows were added.
  Future<int> addIngredientsToGrocery(
    List<MogoIngredient> ingredients, {
    required double factor,
  }) async {
    final present = <String>{for (final item in _grocery) item.ingredientName};
    var added = 0;
    for (final ingredient in ingredients) {
      if (ingredient.name.isEmpty || !present.add(ingredient.name)) {
        continue;
      }
      _grocery.add(
        MogoGroceryItem(
          id: 'grocery-added-${_grocerySerial++}',
          name: ingredient.label,
          note: ingredient.note,
          amount: MogoAmountLabel.line(
            ingredient.amount * factor,
            ingredient.unit,
          ),
          checked: false,
          group: 'Жороос',
          ingredientName: ingredient.name,
        ),
      );
      added++;
    }
    if (added == 0) {
      return 0;
    }
    await _repository.saveGrocery(List<MogoGroceryItem>.of(_grocery));
    notifyListeners();
    return added;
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
  }) async {
    final canonical = mogoCanonicalName(name);
    if (canonical.isEmpty || pantryHas(canonical)) {
      return false;
    }
    _pantry.add(
      MogoPantryItem(
        id: 'pantry-${_pantrySerial++}',
        name: canonical,
        label: label.trim(),
        detail: detail,
        expiryLabel: expiryLabel,
      ),
    );
    await _repository.savePantry(List<MogoPantryItem>.of(_pantry));
    notifyListeners();
    return true;
  }

  Future<void> removePantryIngredient(String name) async {
    final canonical = mogoCanonicalName(name);
    final next = <MogoPantryItem>[
      for (final item in _pantry)
        if (item.name != canonical) item,
    ];
    if (next.length == _pantry.length) {
      return;
    }
    _pantry
      ..clear()
      ..addAll(next);
    await _repository.savePantry(List<MogoPantryItem>.of(_pantry));
    notifyListeners();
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

  Future<void> replacePreferences(MogoPreferences preferences) async {
    if (preferences == _preferences) {
      return;
    }
    _preferences = preferences;
    await _repository.savePreferences(preferences);
    notifyListeners();
  }

  bool get onboardingSeen => _onboardingSeen;

  Future<void> markOnboardingSeen() async {
    if (_onboardingSeen) {
      return;
    }
    _onboardingSeen = true;
    await _repository.saveOnboardingSeen(seen: true);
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
