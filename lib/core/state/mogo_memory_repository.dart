import '../../features/catalog/mogo_demo.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// In-memory [MogoRepository]. [MogoMemoryRepository.seeded] copies the
/// demo grocery and pantry into user state. Favorites start empty so a
/// fresh install never stores demo ids that are absent from the catalog.
/// Nothing is written to disk or the network.
class MogoMemoryRepository implements MogoRepository {
  MogoMemoryRepository({
    Set<String> favorites = const <String>{},
    List<MogoGroceryItem> grocery = const <MogoGroceryItem>[],
    List<MogoPantryItem> pantry = const <MogoPantryItem>[],
    MogoPreferences? preferences,
    this._onboardingSeen = false,
    this._mealPlan,
    List<MogoRecipe>? recipeCatalog,
  }) : _favorites = Set<String>.of(favorites),
       _grocery = List<MogoGroceryItem>.of(grocery),
       _pantry = List<MogoPantryItem>.of(pantry),
       _preferences = preferences ?? MogoPreferences.defaults,
       catalog = List<MogoRecipe>.unmodifiable(
         recipeCatalog ?? MogoDemo.recipes,
       );

  /// Demo grocery and pantry. Favorites start empty. Preferences and
  /// onboarding use their defaults (onboarding not yet seen).
  factory MogoMemoryRepository.seeded() {
    return MogoMemoryRepository(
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
  MogoMealPlan? _mealPlan;

  @override
  Future<Set<String>> loadFavorites() async => Set<String>.of(_favorites);

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    _favorites = Set<String>.of(ids);
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() async =>
      List<MogoGroceryItem>.of(_grocery);

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) async {
    _grocery = List<MogoGroceryItem>.of(items);
  }

  @override
  Future<List<MogoPantryItem>> loadPantry() async =>
      List<MogoPantryItem>.of(_pantry);

  @override
  Future<void> savePantry(List<MogoPantryItem> items) async {
    _pantry = List<MogoPantryItem>.of(items);
  }

  @override
  Future<MogoPreferences> loadPreferences() async => _preferences;

  @override
  Future<void> savePreferences(MogoPreferences preferences) async {
    _preferences = preferences;
  }

  @override
  Future<bool> loadOnboardingSeen() async => _onboardingSeen;

  @override
  Future<void> saveOnboardingSeen({required bool seen}) async {
    _onboardingSeen = seen;
  }

  @override
  Future<MogoMealPlan> loadMealPlan(String weekStart) async {
    final stored = _mealPlan;
    if (stored == null || stored.weekStart != weekStart) {
      return MogoMealPlan.empty(weekStart);
    }
    return MogoMealPlan(
      weekStart: stored.weekStart,
      slots: List<MogoMealSlot>.of(stored.slots),
    );
  }

  @override
  Future<void> saveMealPlan(MogoMealPlan plan) async {
    _mealPlan = MogoMealPlan(
      weekStart: plan.weekStart,
      slots: List<MogoMealSlot>.of(plan.slots),
    );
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
  'Тальятелле гоймон': 'тальятелле',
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
