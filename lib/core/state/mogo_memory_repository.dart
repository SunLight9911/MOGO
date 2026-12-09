import '../../features/catalog/mogo_demo.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// In-memory [MogoRepository]. [MogoMemoryRepository.seeded] copies the
/// demo catalog into user state. Nothing is written to disk or the network.
class MogoMemoryRepository implements MogoRepository {
  MogoMemoryRepository({
    Set<String> favorites = const <String>{},
    List<MogoGroceryItem> grocery = const <MogoGroceryItem>[],
    List<MogoPantryItem> pantry = const <MogoPantryItem>[],
    MogoPreferences? preferences,
    this._onboardingSeen = false,
    List<MogoRecipe>? recipeCatalog,
  }) : _favorites = Set<String>.of(favorites),
       _grocery = List<MogoGroceryItem>.of(grocery),
       _pantry = List<MogoPantryItem>.of(pantry),
       _preferences = preferences ?? MogoPreferences.defaults,
       catalog = List<MogoRecipe>.unmodifiable(
         recipeCatalog ?? MogoDemo.recipes,
       );

  /// Demo favorites, grocery, and pantry. Preferences and onboarding use
  /// their defaults (onboarding not yet seen).
  factory MogoMemoryRepository.seeded() {
    return MogoMemoryRepository(
      favorites: <String>{
        for (final recipe in MogoDemo.recipes)
          if (recipe.favorite) recipe.id,
      },
      grocery: _seedGrocery(),
      pantry: MogoDemo.pantry,
      preferences: MogoPreferences.defaults,
    );
  }

  /// Recipe catalog used to build a store. Not user state and not saved.
  final List<MogoRecipe> catalog;

  Set<String> _favorites;
  List<MogoGroceryItem> _grocery;
  List<MogoPantryItem> _pantry;
  MogoPreferences _preferences;
  bool _onboardingSeen;

  @override
  Set<String> loadFavorites() => Set<String>.of(_favorites);

  @override
  void saveFavorites(Set<String> ids) {
    _favorites = Set<String>.of(ids);
  }

  @override
  List<MogoGroceryItem> loadGrocery() => List<MogoGroceryItem>.of(_grocery);

  @override
  void saveGrocery(List<MogoGroceryItem> items) {
    _grocery = List<MogoGroceryItem>.of(items);
  }

  @override
  List<MogoPantryItem> loadPantry() => List<MogoPantryItem>.of(_pantry);

  @override
  void savePantry(List<MogoPantryItem> items) {
    _pantry = List<MogoPantryItem>.of(items);
  }

  @override
  MogoPreferences loadPreferences() => _preferences;

  @override
  void savePreferences(MogoPreferences preferences) {
    _preferences = preferences;
  }

  @override
  bool loadOnboardingSeen() => _onboardingSeen;

  @override
  void saveOnboardingSeen({required bool seen}) {
    _onboardingSeen = seen;
  }
}

/// Display name on the demo grocery list -> canonical ingredient name.
const Map<String, String> _groceryIngredientNames = <String, String>{
  'Сонгино': 'сонгино',
  'Сармис': 'сармис',
  'Шинэхэн бууцай': 'бууцай',
  'Авокадо': 'авокадо',
  'Тахианы цээж мах': 'тахианы цээж',
  'Үхрийн зөөлөн мах': 'үхрийн зөөлөн мах',
  'Өндөг': 'өндөг',
  '33% шингэн цөцгий': 'цөцгий',
  'Пармезан бяслаг': 'пармезан',
  'Сүү (Шинэ сүү)': 'сүү',
  'Pasta (Tagliatelle)': 'тальятелле',
  'Оливын тос': 'оливын тос',
  'Цөцгийн тос': 'цөцгийн тос',
  'Будаа': 'будаа',
  'Давс': 'давс',
};

List<MogoGroceryItem> _seedGrocery() {
  final items = MogoDemo.grocery;
  return <MogoGroceryItem>[
    for (var i = 0; i < items.length; i++)
      MogoGroceryItem(
        id: 'grocery-$i',
        name: items[i].name,
        note: items[i].note,
        amount: items[i].amount,
        checked: items[i].checked,
        group: items[i].group,
        ingredientName:
            _groceryIngredientNames[items[i].name] ??
            mogoCanonicalName(items[i].name),
      ),
  ];
}
