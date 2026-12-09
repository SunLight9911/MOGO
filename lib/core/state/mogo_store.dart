import 'package:flutter/material.dart';

import '../../features/catalog/mogo_recipe.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// App state for recipes and the signed-in cook's lists.
///
/// The recipe catalog is passed in and is not saved. Favorites, grocery,
/// pantry, preferences, and [onboardingSeen] are loaded from [repository]
/// and saved back through that same interface. Unknown favorite ids are
/// ignored. The onboarding screen still decides when to show itself;
/// [markOnboardingSeen] is the hook a later flow can call.
class MogoStore extends ChangeNotifier {
  MogoStore({
    required MogoRepository repository,
    required List<MogoRecipe> recipes,
  }) : _repository = repository,
       _recipes = List<MogoRecipe>.unmodifiable(recipes) {
    if (recipes.isEmpty) {
      throw ArgumentError.value(recipes, 'recipes', 'Recipe catalog is empty.');
    }
    _recipeIds = <String>{for (final recipe in _recipes) recipe.id};
    _favorites = <String>{
      for (final id in repository.loadFavorites())
        if (_recipeIds.contains(id)) id,
    };
    _grocery = List<MogoGroceryItem>.of(repository.loadGrocery());
    _pantry = List<MogoPantryItem>.of(repository.loadPantry());
    _preferences = repository.loadPreferences();
    _onboardingSeen = repository.loadOnboardingSeen();
    _grocerySerial = _grocery.length;
    _pantrySerial = _pantry.length;
  }

  final MogoRepository _repository;
  final List<MogoRecipe> _recipes;
  late final Set<String> _recipeIds;
  late final Set<String> _favorites;
  late List<MogoGroceryItem> _grocery;
  late List<MogoPantryItem> _pantry;
  late MogoPreferences _preferences;
  late bool _onboardingSeen;
  late int _grocerySerial;
  late int _pantrySerial;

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
  void toggleFavorite(String id) {
    if (!_recipeIds.contains(id)) {
      return;
    }
    if (!_favorites.add(id)) {
      _favorites.remove(id);
    }
    _repository.saveFavorites(Set<String>.of(_favorites));
    notifyListeners();
  }

  List<MogoGroceryItem> get grocery =>
      List<MogoGroceryItem>.unmodifiable(_grocery);

  void setGroceryChecked(int index, {required bool checked}) {
    if (index < 0 || index >= _grocery.length) {
      return;
    }
    if (_grocery[index].checked == checked) {
      return;
    }
    _grocery[index] = _grocery[index].copyWith(checked: checked);
    _repository.saveGrocery(List<MogoGroceryItem>.of(_grocery));
    notifyListeners();
  }

  /// Clears every check. Rows stay on the list.
  void uncheckAllGrocery() {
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
    _repository.saveGrocery(List<MogoGroceryItem>.of(_grocery));
    notifyListeners();
  }

  /// Appends ingredients that are not already on the list.
  /// Returns how many rows were added.
  int addIngredientsToGrocery(
    List<MogoIngredient> ingredients, {
    required double factor,
  }) {
    final present = <String>{for (final item in _grocery) item.ingredientName};
    var added = 0;
    for (final ingredient in ingredients) {
      if (ingredient.name.isEmpty || !present.add(ingredient.name)) {
        continue;
      }
      final amount = (ingredient.amount * factor).round();
      _grocery.add(
        MogoGroceryItem(
          id: 'grocery-added-${_grocerySerial++}',
          name: ingredient.label,
          note: ingredient.note,
          amount: '$amount ${ingredient.unit}',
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
    _repository.saveGrocery(List<MogoGroceryItem>.of(_grocery));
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

  /// Ignores a blank name. Does not collapse duplicate names.
  void addPantryItem({
    required String name,
    required String label,
    required String detail,
    String? expiryLabel,
  }) {
    final canonical = mogoCanonicalName(name);
    if (canonical.isEmpty) {
      return;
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
    _repository.savePantry(List<MogoPantryItem>.of(_pantry));
    notifyListeners();
  }

  void removePantryIngredient(String name) {
    final canonical = mogoCanonicalName(name);
    final next = <MogoPantryItem>[
      for (final item in _pantry)
        if (item.name != canonical) item,
    ];
    if (next.length == _pantry.length) {
      return;
    }
    _pantry = next;
    _repository.savePantry(List<MogoPantryItem>.of(_pantry));
    notifyListeners();
  }

  MogoPreferences get preferences => _preferences;

  void replacePreferences(MogoPreferences preferences) {
    if (preferences == _preferences) {
      return;
    }
    _preferences = preferences;
    _repository.savePreferences(preferences);
    notifyListeners();
  }

  bool get onboardingSeen => _onboardingSeen;

  void markOnboardingSeen() {
    if (_onboardingSeen) {
      return;
    }
    _onboardingSeen = true;
    _repository.saveOnboardingSeen(seen: true);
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
