import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_prefs_repository.dart';
import 'package:mogo/core/state/mogo_user_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<MogoPrefsRepository> open(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return MogoPrefsRepository.open();
  }

  test('missing keys are seeded and an empty list stays empty', () async {
    final seeded = MogoMemoryRepository.seeded();
    final fresh = await open(<String, Object>{});

    expect(await fresh.loadFavorites(), isEmpty);
    expect(await seeded.loadFavorites(), isEmpty);
    expect(await fresh.loadGrocery(), hasLength(15));
    expect(await fresh.loadPantry(), hasLength(8));
    expect(await fresh.loadPreferences(), MogoPreferences.defaults);
    expect(await fresh.loadOnboardingSeen(), isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(MogoPrefsRepository.schemaVersionKey), 1);
    expect(prefs.containsKey(MogoPrefsRepository.favoritesKey), isTrue);
    expect(prefs.containsKey(MogoPrefsRepository.groceryKey), isTrue);
    expect(prefs.containsKey(MogoPrefsRepository.pantryKey), isTrue);

    final empty = await open(<String, Object>{
      MogoPrefsRepository.favoritesKey: '[]',
      MogoPrefsRepository.groceryKey: '[]',
      MogoPrefsRepository.pantryKey: '[]',
      MogoPrefsRepository.schemaVersionKey: 1,
    });
    expect(await empty.loadFavorites(), isEmpty);
    expect(await empty.loadGrocery(), isEmpty);
    expect(await empty.loadPantry(), isEmpty);

    final stored = await SharedPreferences.getInstance();
    expect(stored.getString(MogoPrefsRepository.favoritesKey), '[]');
    expect(stored.getString(MogoPrefsRepository.groceryKey), '[]');
    expect(stored.getString(MogoPrefsRepository.pantryKey), '[]');
    expect(stored.getInt(MogoPrefsRepository.schemaVersionKey), 1);
  });

  test('saved user state round-trips through a new repository', () async {
    final first = await open(<String, Object>{});
    await first.saveFavorites(<String>{'bansh', 'tsuivan'});
    await first.saveGrocery(<MogoGroceryItem>[
      const MogoGroceryItem(
        id: 'g1',
        name: 'Сонгино',
        note: 'нэг',
        amount: '1 ш',
        checked: true,
        group: 'Ногоо',
        ingredientName: 'сонгино',
      ),
    ]);
    await first.savePantry(<MogoPantryItem>[
      const MogoPantryItem(
        id: 'p1',
        name: 'өндөг',
        label: 'Өндөг',
        detail: '6 ш',
      ),
    ]);
    await first.savePreferences(MogoPreferences(people: 4, timeIndex: 2));
    await first.saveOnboardingSeen(seen: true);

    final second = await MogoPrefsRepository.open();
    expect(await second.loadFavorites(), <String>{'bansh', 'tsuivan'});
    final grocery = await second.loadGrocery();
    expect(grocery, hasLength(1));
    expect(grocery.single.checked, isTrue);
    expect(grocery.single.ingredientName, 'сонгино');
    final pantry = await second.loadPantry();
    expect(pantry.single.name, 'өндөг');
    expect(pantry.single.expiryLabel, isNull);
    expect((await second.loadPreferences()).people, 4);
    expect((await second.loadPreferences()).timeIndex, 2);
    expect(await second.loadOnboardingSeen(), isTrue);
  });

  test('pepper aliases collapse and corrupted JSON is replaced', () async {
    final aliased = await open(<String, Object>{
      MogoPrefsRepository.pantryKey: jsonEncode(<Object?>[
        <String, Object?>{
          'id': 'a',
          'name': 'хар чинжүү',
          'label': 'Хар чинжүү',
          'detail': 'нунтаг',
        },
        <String, Object?>{
          'id': 'b',
          'name': 'хар перец',
          'label': 'Хар перец',
          'detail': 'хуучин',
        },
        <String, Object?>{
          'id': 'c',
          'name': 'перец',
          'label': 'Перец',
          'detail': 'нэр',
        },
        <String, Object?>{
          'id': 'd',
          'name': 'перц',
          'label': 'Перц',
          'detail': 'давхар',
        },
      ]),
      MogoPrefsRepository.groceryKey: jsonEncode(<Object?>[
        <String, Object?>{
          'id': 'g1',
          'name': 'Хар чинжүү',
          'note': 'нунтаг',
          'amount': '1 чимх',
          'checked': false,
          'group': 'Амтлагч',
          'ingredientName': 'хар чинжүү',
        },
        <String, Object?>{
          'id': 'g2',
          'name': 'Хар перец',
          'note': 'хуучин',
          'amount': '1 чимх',
          'checked': false,
          'group': 'Амтлагч',
          'ingredientName': 'хар перец',
        },
      ]),
    });

    final pantry = await aliased.loadPantry();
    expect(pantry.map((item) => item.name), <String>['хар чинжүү', 'чинжүү']);
    final grocery = await aliased.loadGrocery();
    expect(grocery, hasLength(1));
    expect(grocery.single.ingredientName, 'хар чинжүү');

    final broken = await open(<String, Object>{
      MogoPrefsRepository.favoritesKey: '{not json',
      MogoPrefsRepository.groceryKey: '{"nope":true}',
      MogoPrefsRepository.pantryKey: 'null',
      MogoPrefsRepository.preferencesKey: '[1, 2]',
      MogoPrefsRepository.onboardingSeenKey: 'yes',
      MogoPrefsRepository.schemaVersionKey: 'bad',
    });
    final seeded = MogoMemoryRepository.seeded();
    expect(await broken.loadFavorites(), await seeded.loadFavorites());
    expect(await broken.loadGrocery(), hasLength(15));
    expect(await broken.loadPantry(), hasLength(8));
    expect(await broken.loadPreferences(), MogoPreferences.defaults);
    expect(await broken.loadOnboardingSeen(), isFalse);

    final repaired = await SharedPreferences.getInstance();
    expect(repaired.getInt(MogoPrefsRepository.schemaVersionKey), 1);
    expect(
      () => jsonDecode(repaired.getString(MogoPrefsRepository.pantryKey)!),
      returnsNormally,
    );
    expect(await broken.loadPantry(), hasLength(8));
  });
}
