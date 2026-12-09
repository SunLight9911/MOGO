import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_repository.dart';
import 'package:mogo/core/state/mogo_store.dart';
import 'package:mogo/core/state/mogo_user_state.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';

void main() {
  test('seeded repository round-trips user state through a new store', () {
    final repository = MogoMemoryRepository.seeded();
    final store = MogoStore(
      repository: repository,
      recipes: repository.catalog,
    );

    expect(store.recipes, hasLength(MogoDemo.recipes.length));
    expect(store.favorites, <String>{
      'pasta',
      'noodles',
      'avocado',
      'teriyaki',
      'salmon',
      'buuz',
      'cake',
    });
    expect(store.grocery, hasLength(15));
    expect(store.pantry, hasLength(8));
    expect(store.pantry.where((item) => item.expiring), hasLength(3));
    expect(store.onboardingSeen, isFalse);
    expect(store.preferences, MogoPreferences.defaults);
    expect(store.pantryHas('сармис'), isTrue);
    expect(store.pantryHas('феттучини'), isFalse);
    expect(store.recipeById('missing').id, MogoDemo.recipes.first.id);

    final garlic = store.grocery.firstWhere((item) => item.name == 'Сармис');
    expect(garlic.checked, isFalse);
    expect(garlic.ingredientName, 'сармис');
    expect(
      store.grocery
          .firstWhere((item) => item.name == 'Тахианы цээж мах')
          .ingredientName,
      'тахианы цээж',
    );

    store.toggleFavorite('khuushuur');
    store.toggleFavorite('deleted-id');
    final garlicIndex = store.grocery.indexWhere(
      (item) => item.name == 'Сармис',
    );
    store.setGroceryChecked(garlicIndex, checked: true);
    store.addPantryItem(name: '  Лууван ', label: 'Лууван', detail: '1 ш');
    store.replacePreferences(MogoPreferences(people: 4));
    store.markOnboardingSeen();

    final again = MogoStore(
      repository: repository,
      recipes: repository.catalog,
    );
    expect(again.isFavorite('khuushuur'), isTrue);
    expect(again.favorites, hasLength(8));
    expect(again.isFavorite('deleted-id'), isFalse);
    expect(
      again.grocery.firstWhere((item) => item.name == 'Сармис').checked,
      isTrue,
    );
    expect(again.pantry, hasLength(9));
    expect(again.pantryHas('лууван'), isTrue);
    expect(again.preferences.people, 4);
    expect(again.onboardingSeen, isTrue);

    again.toggleFavorite('khuushuur');
    expect(again.favorites, isNot(contains('khuushuur')));
    expect(repository.loadFavorites(), isNot(contains('khuushuur')));
    expect(repository.loadFavorites(), isNot(contains('deleted-id')));
  });

  test('store ignores unknown favorite ids and does not duplicate', () {
    final repository = _FakeRepository(favorites: <String>{'pasta', 'ghost'});
    final store = MogoStore(repository: repository, recipes: MogoDemo.recipes);
    var notices = 0;
    store.addListener(() => notices++);

    expect(store.isFavorite('pasta'), isTrue);
    expect(store.isFavorite('ghost'), isFalse);
    expect(repository.favoriteSaves, 0);

    store.toggleFavorite('ghost');
    store.toggleFavorite('');
    expect(notices, 0);
    expect(repository.favoriteSaves, 0);
    expect(repository.favoriteIds, contains('ghost'));

    store.toggleFavorite('noodles');
    expect(store.favorites, <String>{'pasta', 'noodles'});
    expect(repository.favoriteIds, <String>{'pasta', 'noodles'});
    store.toggleFavorite('noodles');
    store.toggleFavorite('pasta');
    store.toggleFavorite('pasta');
    expect(store.favorites, <String>{'pasta'});
    expect(repository.favoriteIds, <String>{'pasta'});
    expect(repository.favoriteSaves, 4);
    expect(notices, 4);
  });

  test('grocery, pantry, and preferences save only when they change', () {
    final repository = _FakeRepository(
      grocery: <MogoGroceryItem>[
        const MogoGroceryItem(
          id: 'g',
          name: 'Сармис',
          note: 'note',
          amount: '2 хумс',
          checked: false,
          group: 'Ногоо, жимс',
          ingredientName: 'сармис',
        ),
      ],
      pantry: MogoDemo.pantry,
    );
    final store = MogoStore(repository: repository, recipes: MogoDemo.recipes);

    store.setGroceryChecked(-1, checked: true);
    store.setGroceryChecked(4, checked: true);
    store.setGroceryChecked(0, checked: false);
    expect(repository.grocerySaves, 0);

    store.setGroceryChecked(0, checked: true);
    expect(repository.grocery.first.checked, isTrue);
    expect(repository.grocerySaves, 1);
    store.uncheckAllGrocery();
    expect(repository.grocery.single.checked, isFalse);
    expect(repository.grocerySaves, 2);
    store.uncheckAllGrocery();
    expect(repository.grocerySaves, 2);

    final duplicate = store.addIngredientsToGrocery(<MogoIngredient>[
      const MogoIngredient(
        name: 'сармис',
        label: 'Сармис',
        note: 'note',
        amount: 1,
        unit: 'хумс',
      ),
    ], factor: 1);
    expect(duplicate, 0);
    expect(repository.grocerySaves, 2);

    final added = store.addIngredientsToGrocery(<MogoIngredient>[
      const MogoIngredient(
        name: 'улаан лооль',
        label: 'Болсон улаан лооль',
        note: 'шоо',
        amount: 1,
        unit: 'ш',
      ),
    ], factor: 2);
    expect(added, 1);
    expect(store.grocery.last.amount, '2 ш');
    expect(store.grocery.last.group, 'Жороос');
    expect(
      store.addIngredientsToGrocery(<MogoIngredient>[
        const MogoIngredient(
          name: 'улаан лооль',
          label: 'Болсон улаан лооль',
          note: 'шоо',
          amount: 3,
          unit: 'ш',
        ),
      ], factor: 1),
      0,
    );
    expect(store.grocery, hasLength(2));

    store.addPantryItem(name: '   ', label: 'хоосон', detail: '0');
    store.removePantryIngredient('байхгүй');
    expect(repository.pantrySaves, 0);
    expect(store.pantry, hasLength(8));

    store.removePantryIngredient('Сармис');
    expect(store.pantryHas('сармис'), isFalse);
    expect(repository.pantrySaves, 1);
    expect(repository.pantry, hasLength(7));

    store.replacePreferences(MogoPreferences());
    expect(repository.preferenceSaves, 0);
    store.replacePreferences(MogoPreferences(people: 3));
    expect(repository.preferenceSaves, 1);
    expect(repository.preferences.people, 3);

    store.markOnboardingSeen();
    store.markOnboardingSeen();
    expect(repository.onboardingSaves, 1);
    expect(repository.onboardingSeen, isTrue);

    expect(
      () => MogoStore(repository: repository, recipes: const <MogoRecipe>[]),
      throwsArgumentError,
    );
  });
}

class _FakeRepository implements MogoRepository {
  _FakeRepository({
    Set<String>? favorites,
    List<MogoGroceryItem>? grocery,
    List<MogoPantryItem>? pantry,
    MogoPreferences? preferences,
  }) : favoriteIds = Set<String>.of(favorites ?? const <String>{}),
       grocery = List<MogoGroceryItem>.of(grocery ?? const <MogoGroceryItem>[]),
       pantry = List<MogoPantryItem>.of(pantry ?? const <MogoPantryItem>[]),
       preferences = preferences ?? MogoPreferences.defaults;

  Set<String> favoriteIds;
  List<MogoGroceryItem> grocery;
  List<MogoPantryItem> pantry;
  MogoPreferences preferences;
  bool onboardingSeen = false;
  int favoriteSaves = 0;
  int grocerySaves = 0;
  int pantrySaves = 0;
  int preferenceSaves = 0;
  int onboardingSaves = 0;

  @override
  Set<String> loadFavorites() => Set<String>.of(favoriteIds);

  @override
  void saveFavorites(Set<String> ids) {
    favoriteIds = Set<String>.of(ids);
    favoriteSaves++;
  }

  @override
  List<MogoGroceryItem> loadGrocery() => List<MogoGroceryItem>.of(grocery);

  @override
  void saveGrocery(List<MogoGroceryItem> items) {
    grocery = List<MogoGroceryItem>.of(items);
    grocerySaves++;
  }

  @override
  List<MogoPantryItem> loadPantry() => List<MogoPantryItem>.of(pantry);

  @override
  void savePantry(List<MogoPantryItem> items) {
    pantry = List<MogoPantryItem>.of(items);
    pantrySaves++;
  }

  @override
  MogoPreferences loadPreferences() => preferences;

  @override
  void savePreferences(MogoPreferences value) {
    preferences = value;
    preferenceSaves++;
  }

  @override
  bool loadOnboardingSeen() => onboardingSeen;

  @override
  void saveOnboardingSeen({required bool seen}) {
    onboardingSeen = seen;
    onboardingSaves++;
  }
}
