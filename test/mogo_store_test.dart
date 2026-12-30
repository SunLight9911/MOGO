import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_repository.dart';
import 'package:mogo/core/state/mogo_store.dart';
import 'package:mogo/core/state/mogo_user_state.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';

void main() {
  test(
    'seeded repository round-trips user state through a new store',
    () async {
      final repository = MogoMemoryRepository.seeded();
      final store = await MogoStore.open(
        repository: repository,
        recipes: repository.catalog,
      );

      expect(store.recipes, hasLength(MogoDemo.recipes.length));
      expect(store.favorites, isEmpty);
      expect(store.grocery, hasLength(15));
      expect(store.pantry, hasLength(8));
      expect(store.pantry.where((item) => item.expiring), hasLength(3));
      expect(store.onboardingSeen, isFalse);
      expect(store.preferences, MogoPreferences.defaults);
      expect(store.pantryHas('сармис'), isTrue);
      expect(store.pantryHas('феттучини'), isFalse);
      expect(store.tryRecipeById('missing'), isNull);
      expect(() => store.recipeById('missing'), throwsArgumentError);

      final garlic = store.grocery.firstWhere((item) => item.name == 'Сармис');
      expect(garlic.checked, isFalse);
      expect(garlic.ingredientName, 'сармис');
      expect(
        store.grocery
            .firstWhere((item) => item.name == 'Тахианы цээж мах')
            .ingredientName,
        'тахианы цээж',
      );

      await store.toggleFavorite('khuushuur');
      await store.toggleFavorite('deleted-id');
      final garlicIndex = store.grocery.indexWhere(
        (item) => item.name == 'Сармис',
      );
      await store.setGroceryChecked(garlicIndex, checked: true);
      expect(
        await store.addPantryItem(
          name: '  Лууван ',
          label: 'Лууван',
          detail: '1 ш',
        ),
        isTrue,
      );
      expect(
        await store.addPantryItem(
          name: 'лууван',
          label: 'Лууван',
          detail: 'дахин',
        ),
        isFalse,
      );
      await store.replacePreferences(MogoPreferences(people: 4));
      await store.markOnboardingSeen();

      final again = await MogoStore.open(
        repository: repository,
        recipes: repository.catalog,
      );
      expect(again.isFavorite('khuushuur'), isTrue);
      expect(again.favorites, hasLength(1));
      expect(again.isFavorite('deleted-id'), isFalse);
      expect(
        again.grocery.firstWhere((item) => item.name == 'Сармис').checked,
        isTrue,
      );
      expect(again.pantry, hasLength(9));
      expect(again.pantryHas('лууван'), isTrue);
      expect(again.preferences.people, 4);
      expect(again.onboardingSeen, isTrue);

      await again.toggleFavorite('khuushuur');
      expect(again.favorites, isNot(contains('khuushuur')));
      expect(repository.loadFavorites(), isNot(contains('khuushuur')));
      expect(repository.loadFavorites(), isNot(contains('deleted-id')));
    },
  );

  test('store ignores unknown favorite ids and does not duplicate', () async {
    final repository = _FakeRepository(favorites: <String>{'pasta', 'ghost'});
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );
    var notices = 0;
    store.addListener(() => notices++);

    expect(store.isFavorite('pasta'), isTrue);
    expect(store.isFavorite('ghost'), isFalse);
    expect(repository.favoriteSaves, 0);

    await store.toggleFavorite('ghost');
    await store.toggleFavorite('');
    expect(notices, 0);
    expect(repository.favoriteSaves, 0);
    expect(repository.favoriteIds, contains('ghost'));

    await store.toggleFavorite('noodles');
    expect(store.favorites, <String>{'pasta', 'noodles'});
    expect(repository.favoriteIds, <String>{'pasta', 'noodles'});
    await store.toggleFavorite('noodles');
    await store.toggleFavorite('pasta');
    await store.toggleFavorite('pasta');
    expect(store.favorites, <String>{'pasta'});
    expect(repository.favoriteIds, <String>{'pasta'});
    expect(repository.favoriteSaves, 4);
    expect(notices, 4);
  });

  test('grocery, pantry, and preferences save only when they change', () async {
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
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );

    await store.setGroceryChecked(-1, checked: true);
    await store.setGroceryChecked(4, checked: true);
    await store.setGroceryChecked(0, checked: false);
    expect(repository.grocerySaves, 0);

    await store.setGroceryChecked(0, checked: true);
    expect(repository.grocery.first.checked, isTrue);
    expect(repository.grocerySaves, 1);
    await store.uncheckAllGrocery();
    expect(repository.grocery.single.checked, isFalse);
    expect(repository.grocerySaves, 2);
    await store.uncheckAllGrocery();
    expect(repository.grocerySaves, 2);

    final duplicate = await store.addIngredientsToGrocery(<MogoIngredient>[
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

    final added = await store.addIngredientsToGrocery(<MogoIngredient>[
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
      await store.addIngredientsToGrocery(<MogoIngredient>[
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

    expect(
      await store.addPantryItem(name: '   ', label: 'хоосон', detail: '0'),
      isFalse,
    );
    expect(
      await store.addPantryItem(
        name: 'Сармис',
        label: 'Сармис',
        detail: 'дахин',
      ),
      isFalse,
    );
    await store.removePantryIngredient('байхгүй');
    expect(repository.pantrySaves, 0);
    expect(store.pantry, hasLength(8));

    await store.removePantryIngredient('Сармис');
    expect(store.pantryHas('сармис'), isFalse);
    expect(repository.pantrySaves, 1);
    expect(repository.pantry, hasLength(7));

    await store.replacePreferences(MogoPreferences());
    expect(repository.preferenceSaves, 0);
    await store.replacePreferences(MogoPreferences(people: 3));
    expect(repository.preferenceSaves, 1);
    expect(repository.preferences.people, 3);

    await store.markOnboardingSeen();
    await store.markOnboardingSeen();
    expect(repository.onboardingSaves, 1);
    expect(repository.onboardingSeen, isTrue);

    await expectLater(
      MogoStore.open(repository: repository, recipes: const <MogoRecipe>[]),
      throwsArgumentError,
    );
  });

  test('75% pantry rule ignores salt, water, and oil', () async {
    final store = await MogoStore.open(
      repository: MogoMemoryRepository.seeded(),
      recipes: MogoDemo.recipes,
    );

    final eggs = store.pantryCoverage('eggs');
    expect(eggs.matched, 2);
    expect(eggs.considered, 3);
    expect(eggs.isReady, isFalse);
    expect(store.isReady('eggs'), isFalse);

    final soup = store.pantryCoverage('soup');
    expect(soup.matched, 5);
    expect(soup.considered, 6);
    expect(soup.isReady, isTrue);

    final pasta = store.pantryCoverage('pasta');
    expect(pasta.matched, 4);
    expect(pasta.considered, 5);
    expect(pasta.isReady, isTrue);

    expect(store.readyRecipes().map((recipe) => recipe.id), <String>[
      'soup',
      'pasta',
    ]);
  });

  test('a failed save leaves favorites unchanged', () async {
    final repository = _FailingFavoriteSave();
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );
    expect(store.isFavorite('khuushuur'), isFalse);

    await expectLater(
      store.toggleFavorite('khuushuur'),
      throwsA(isA<StateError>()),
    );
    expect(store.isFavorite('khuushuur'), isFalse);
    expect(repository.favoriteIds, isNot(contains('khuushuur')));

    await expectLater(
      store.toggleFavorite('khuushuur'),
      throwsA(isA<StateError>()),
    );
    expect(repository.favoriteSaves, 2);
    expect(store.isFavorite('khuushuur'), isFalse);
  });

  test('queued favorite toggles of two recipes both persist', () async {
    final repository = _GatedFavoriteSave();
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );

    final first = store.toggleFavorite('pasta');
    final second = store.toggleFavorite('khuushuur');
    await pumpEventQueue();
    expect(repository.gates, hasLength(1));
    repository.gates[0].complete();
    await first;
    await pumpEventQueue();
    expect(repository.gates, hasLength(2));
    repository.gates[1].complete();
    await second;

    expect(store.isFavorite('pasta'), isTrue);
    expect(store.isFavorite('khuushuur'), isTrue);
    expect(repository.favoriteIds, store.favorites);
    expect(repository.favoriteSaves, 2);
  });

  test('a failed favorite save rolls back only that recipe', () async {
    final repository = _GatedFavoriteSave(failFirst: true);
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );

    final pasta = store.toggleFavorite('pasta');
    final khuushuur = store.toggleFavorite('khuushuur');
    await pumpEventQueue();
    final pastaFailed = expectLater(pasta, throwsA(isA<StateError>()));
    repository.gates[0].complete();
    await pastaFailed;
    await pumpEventQueue();
    repository.gates[1].complete();
    await khuushuur;

    expect(store.isFavorite('pasta'), isFalse);
    expect(store.isFavorite('khuushuur'), isTrue);
    expect(repository.favoriteIds, <String>{'khuushuur'});
    expect(store.favorites, repository.favoriteIds);
  });

  test('old pepper names alias to чинжүү without a second row', () async {
    expect(
      MogoDemo.byId('noodles').ingredients
          .firstWhere((item) => item.label == 'Хятад байцаа')
          .name,
      'хятад байцаа',
    );
    expect(mogoCanonicalName('Хар перец'), 'хар чинжүү');
    expect(mogoCanonicalName('перец'), 'чинжүү');
    expect(mogoCanonicalName('перц'), 'чинжүү');
    expect(mogoCanonicalName('хар чинжүү'), 'хар чинжүү');

    final repository = _FakeRepository(
      pantry: const <MogoPantryItem>[
        MogoPantryItem(
          id: 'pepper',
          name: 'хар чинжүү',
          label: 'Хар чинжүү',
          detail: 'нунтаг',
        ),
        MogoPantryItem(
          id: 'legacy',
          name: 'хар перец',
          label: 'Хар перец',
          detail: 'хуучин',
        ),
      ],
      grocery: const <MogoGroceryItem>[
        MogoGroceryItem(
          id: 'g-pepper',
          name: 'Хар чинжүү',
          note: 'нунтаг',
          amount: '1 чимх',
          checked: false,
          group: 'Амтлагч',
          ingredientName: 'хар чинжүү',
        ),
        MogoGroceryItem(
          id: 'g-legacy',
          name: 'Хар перец',
          note: 'хуучин',
          amount: '1 чимх',
          checked: false,
          group: 'Амтлагч',
          ingredientName: 'хар перец',
        ),
      ],
    );
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );

    expect(store.pantry, hasLength(1));
    expect(store.pantry.single.name, 'хар чинжүү');
    expect(store.pantryHas('хар перец'), isTrue);
    expect(store.grocery, hasLength(1));
    expect(store.grocery.single.ingredientName, 'хар чинжүү');

    expect(
      await store.addPantryItem(name: 'перец', label: 'Чинжүү', detail: 'шимт'),
      isTrue,
    );
    expect(
      await store.addPantryItem(
        name: 'перц',
        label: 'Чинжүү',
        detail: 'давхар',
      ),
      isFalse,
    );
    expect(store.pantry.map((item) => item.name), <String>[
      'хар чинжүү',
      'чинжүү',
    ]);

    expect(
      await store.addIngredientsToGrocery(<MogoIngredient>[
        const MogoIngredient(
          name: 'хар перец',
          label: 'Хар перец',
          note: 'нунтаг',
          amount: 1,
          unit: 'чимх',
        ),
      ], factor: 1),
      0,
    );
    expect(store.grocery, hasLength(1));
  });

  test(
    'pantry amount and avoid count follow the OpenAPI write limits',
    () async {
      final repository = MogoMemoryRepository.seeded();
      final store = await MogoStore.open(
        repository: repository,
        recipes: repository.catalog,
      );

      expect(
        await store.addPantryItem(
          name: 'Гурил 200000',
          label: 'Гурил 200000',
          detail: '500 г · Шүүгээ',
        ),
        isTrue,
      );
      expect(store.pantryHas('гурил 200000'), isTrue);
      expect(
        await store.addPantryItem(
          name: 'Хэт их',
          label: 'Хэт их',
          detail: '100001 г · Шүүгээ',
        ),
        isFalse,
      );
      expect(store.pantryHas('хэт их'), isFalse);
      expect(
        await store.replacePreferences(
          MogoPreferences(
            avoid: <String>[for (var i = 0; i < 51; i++) 'орц$i'],
          ),
        ),
        isFalse,
      );
      expect(store.preferences.avoid, isNot(hasLength(51)));
    },
  );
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
  Future<Set<String>> loadFavorites() async => Set<String>.of(favoriteIds);

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    favoriteIds = Set<String>.of(ids);
    favoriteSaves++;
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() async =>
      List<MogoGroceryItem>.of(grocery);

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) async {
    grocery = List<MogoGroceryItem>.of(items);
    grocerySaves++;
  }

  @override
  Future<List<MogoPantryItem>> loadPantry() async =>
      List<MogoPantryItem>.of(pantry);

  @override
  Future<void> savePantry(List<MogoPantryItem> items) async {
    pantry = List<MogoPantryItem>.of(items);
    pantrySaves++;
  }

  @override
  Future<MogoPreferences> loadPreferences() async => preferences;

  @override
  Future<void> savePreferences(MogoPreferences value) async {
    preferences = value;
    preferenceSaves++;
  }

  @override
  Future<bool> loadOnboardingSeen() async => onboardingSeen;

  @override
  Future<void> saveOnboardingSeen({required bool seen}) async {
    onboardingSeen = seen;
    onboardingSaves++;
  }

  MogoMealPlan mealPlan = MogoMealPlan.empty('1970-01-05');

  @override
  Future<MogoMealPlan> loadMealPlan(String weekStart) async {
    if (mealPlan.weekStart != weekStart) {
      return MogoMealPlan.empty(weekStart);
    }
    return mealPlan;
  }

  @override
  Future<void> saveMealPlan(MogoMealPlan plan) async {
    mealPlan = plan;
  }
}

class _FailingFavoriteSave extends _FakeRepository {
  @override
  Future<void> saveFavorites(Set<String> ids) async {
    favoriteSaves++;
    throw StateError('disk');
  }
}

class _GatedFavoriteSave extends _FakeRepository {
  _GatedFavoriteSave({this.failFirst = false});

  final bool failFirst;
  final List<Completer<void>> gates = <Completer<void>>[];
  int _calls = 0;

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    _calls++;
    final call = _calls;
    final gate = Completer<void>();
    gates.add(gate);
    await gate.future;
    if (failFirst && call == 1) {
      throw StateError('disk');
    }
    favoriteIds = Set<String>.of(ids);
    favoriteSaves++;
  }
}
