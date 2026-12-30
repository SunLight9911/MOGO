import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_store.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/catalog/mogo_recipe_catalog.dart';

void main() {
  final recipes = MogoRecipeCatalog.parse(
    File('content/recipes/recipes.json').readAsStringSync(),
  );

  test('the asset catalog replaces the 13 demo recipes', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final loaded = await MogoRecipeCatalog.load();

    expect(loaded, hasLength(50));
    expect(recipes, hasLength(50));
    expect(
      loaded.map((recipe) => recipe.id),
      recipes.map((recipe) => recipe.id),
    );
    expect(recipes.map((recipe) => recipe.id).toSet(), hasLength(50));
    expect(
      recipes
          .map((recipe) => recipe.id)
          .toSet()
          .intersection(MogoDemo.recipes.map((recipe) => recipe.id).toSet()),
      isEmpty,
    );
  });

  test('every loaded recipe can be cooked, filtered, and attributed', () {
    final vocabulary = MogoDemo.tagVocabulary.toSet();
    final ingredientSignatures = <String>{};
    final originals = recipes.where((recipe) => recipe.source!.isOriginal);
    final licensed = recipes.where(
      (recipe) => recipe.source!.isCreativeCommons,
    );

    expect(originals, isNotEmpty);
    expect(licensed, isNotEmpty);
    expect(
      licensed.every((recipe) => recipe.source!.license == 'CC-BY-SA-4.0'),
      isTrue,
    );

    final referenced = <String>{};
    for (final recipe in recipes) {
      final image = recipe.image;
      if (image != null) {
        final expected = 'assets/images/recipes/${recipe.id}.webp';
        expect(image, expected, reason: recipe.id);
        expect(File(expected).existsSync(), isTrue, reason: expected);
        referenced.add(expected);
      }
      expect(recipe.rating, isNull, reason: recipe.id);
      expect(recipe.favorite, isFalse, reason: recipe.id);
      expect(recipe.ingredients, isNotEmpty, reason: recipe.id);
      expect(recipe.steps, isNotEmpty, reason: recipe.id);
      expect(recipe.tags, isNotEmpty, reason: recipe.id);
      expect(recipe.baseServings, greaterThan(0));
      expect(recipe.portions, '${recipe.baseServings} хүний порц');
      expect(recipe.source, isNotNull);

      final names = recipe.ingredients.map((item) => item.name).toList();
      expect(names.toSet(), hasLength(names.length), reason: recipe.id);
      for (final item in recipe.ingredients) {
        expect(item.name, isNot(contains('перец')), reason: item.name);
        expect(item.name, isNot(contains('перц')), reason: item.name);
        expect(item.amount, greaterThan(0));
      }
      for (final tag in recipe.tags) {
        expect(vocabulary, contains(tag), reason: '${recipe.id} $tag');
      }
      if (recipe.tags.contains('хурдан')) {
        expect(recipe.minutes, lessThanOrEqualTo(MogoDemo.quickMinutes));
      }
      var seconds = 0;
      for (final step in recipe.steps) {
        expect(step.title.trim(), isNotEmpty);
        expect(step.body.trim(), isNotEmpty);
        seconds += step.timerSeconds ?? 0;
      }
      expect(recipe.minutes, (seconds / 60).round(), reason: recipe.id);
      ingredientSignatures.add(names.join('|'));

      final source = recipe.source!;
      if (source.isOriginal) {
        expect(source.license, 'MOGO-original');
        expect(source.author, isNull);
        expect(source.url, isNull);
      } else {
        expect(source.title, isNotEmpty);
        expect(source.author, 'Wikibooks contributors');
        expect(source.url, startsWith('https://'));
        expect(source.licenseLabel, 'CC BY-SA 4.0');
        expect(source.modified, isTrue);
      }
    }

    expect(ingredientSignatures.length, greaterThan(40));

    final webps = Directory('assets/images/recipes')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.webp'))
        .toList();
    expect(webps, isNotEmpty);
    for (final file in webps) {
      final relative = 'assets/images/recipes/${file.uri.pathSegments.last}';
      expect(
        referenced,
        contains(relative),
        reason: 'orphan recipe photo $relative',
      );
      expect(
        file.lengthSync(),
        lessThanOrEqualTo(200 * 1024),
        reason: relative,
      );
    }
  });

  test(
    'pantry matching, favorites, and grocery work on the full catalog',
    () async {
      final repository = MogoMemoryRepository.seeded();
      final store = await MogoStore.open(
        repository: repository,
        recipes: recipes,
      );

      expect(store.favorites, isEmpty);
      expect(store.pantry, hasLength(8));
      expect(store.grocery, isNotEmpty);

      for (final recipe in recipes) {
        final coverage = store.pantryCoverage(recipe.id);
        expect(coverage.matched, inInclusiveRange(0, coverage.considered));
        expect(store.isReady(recipe.id), coverage.isReady);
      }
      expect(
        store.readyRecipes().every((recipe) => store.isReady(recipe.id)),
        isTrue,
      );

      final bansh = store.recipeById('bansh');
      final added = await store.addIngredientsToGrocery(
        bansh.ingredients,
        factor: 1,
      );
      expect(added, greaterThan(0));
      expect(
        await store.addIngredientsToGrocery(bansh.ingredients, factor: 2),
        0,
      );

      await store.toggleFavorite('bansh');
      await store.toggleFavorite('missing-recipe');
      expect(store.isFavorite('bansh'), isTrue);
      expect(await repository.loadFavorites(), contains('bansh'));

      final again = await MogoStore.open(
        repository: repository,
        recipes: recipes,
      );
      expect(again.isFavorite('bansh'), isTrue);
      expect(again.grocery.length, store.grocery.length);
    },
  );
}
