import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';

void main() {
  test('byId returns the recipe with that id', () {
    expect(MogoDemo.recipes, isNotEmpty);
    for (final recipe in MogoDemo.recipes) {
      final found = MogoDemo.byId(recipe.id);
      expect(found.id, recipe.id);
      expect(found.title, recipe.title);
      expect(identical(found, recipe), isTrue);
    }
  });

  test('byId falls back to the first recipe for an unknown id', () {
    expect(MogoDemo.recipes.first.id, 'pasta');

    for (final id in <String>['does-not-exist', '', 'PASTA', 'Pasta', ' ']) {
      final found = MogoDemo.byId(id);
      expect(found.id, 'pasta', reason: 'id "$id"');
      expect(identical(found, MogoDemo.recipes.first), isTrue);
    }
  });

  test('demo recipes have unique ids and complete fields', () {
    final ids = MogoDemo.recipes.map((recipe) => recipe.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(
      ids,
      containsAll(<String>[
        'pasta',
        'khuushuur',
        'noodles',
        'avocado',
        'teriyaki',
        'salmon',
        'pesto',
        'seafood',
        'mushroom',
        'buuz',
        'cake',
        'eggs',
        'soup',
      ]),
    );

    for (final recipe in MogoDemo.recipes) {
      expect(recipe.id.trim(), recipe.id);
      expect(recipe.id, isNotEmpty);
      expect(recipe.title.trim(), isNotEmpty);
      expect(recipe.blurb.trim(), isNotEmpty);
      expect(recipe.cuisine.trim(), isNotEmpty);
      expect(recipe.meal.trim(), isNotEmpty);
      expect(recipe.level.trim(), isNotEmpty);
      expect(recipe.portions.trim(), isNotEmpty);
      expect(recipe.image, startsWith('https://'));
      expect(recipe.minutes, greaterThan(0));
      expect(recipe.kcal, greaterThan(0));
      expect(recipe.rating, inInclusiveRange(0, 5));
    }

    expect(MogoDemo.recipes.where((recipe) => recipe.favorite), isNotEmpty);
    expect(MogoDemo.recipes.where((recipe) => !recipe.favorite), isNotEmpty);
  });

  test('grocery rows have unique names and complete fields', () {
    expect(MogoDemo.grocery, isNotEmpty);
    final names = MogoDemo.grocery.map((item) => item.name).toList();
    expect(names.toSet(), hasLength(names.length));

    for (final item in MogoDemo.grocery) {
      expect(item.name.trim(), isNotEmpty);
      expect(item.note.trim(), isNotEmpty);
      expect(item.amount.trim(), isNotEmpty);
      expect(item.group.trim(), isNotEmpty);
    }

    expect(
      MogoDemo.grocery.map((item) => item.group).toSet(),
      containsAll(<String>[
        'Ногоо, жимс',
        'Мах, уураг',
        'Сүү, цагаан идээ',
        'Үр тариа, амтлагч',
      ]),
    );
    expect(MogoDemo.grocery.where((item) => item.checked), isNotEmpty);
    expect(MogoDemo.grocery.where((item) => !item.checked), isNotEmpty);
  });
}
