import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';

void main() {
  Future<void> usePhone(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  test('each recipe has its own ingredients, steps, and tags', () {
    final recipes = MogoDemo.recipes;
    expect(recipes, hasLength(13));
    expect(recipes.map((recipe) => recipe.id).toSet(), hasLength(13));

    final ingredientSignatures = <String>{};
    final stepSignatures = <String>{};
    final vocabulary = MogoDemo.tagVocabulary.toSet();

    for (final recipe in recipes) {
      expect(recipe.ingredients, isNotEmpty, reason: recipe.id);
      expect(recipe.steps, isNotEmpty, reason: recipe.id);
      expect(recipe.tags, isNotEmpty, reason: recipe.id);
      expect(recipe.baseServings, greaterThan(0));

      final names = recipe.ingredients.map((item) => item.name).toList();
      expect(names.toSet(), hasLength(names.length), reason: recipe.id);
      for (final item in recipe.ingredients) {
        expect(item.name, _canonicalKey(item.name), reason: item.label);
        expect(
          item.name,
          matches(RegExp(r'^[а-яёөү]+(?: [а-яёөү]+)*$')),
          reason: item.name,
        );
        expect(item.label.trim(), isNotEmpty);
        expect(item.unit.trim(), isNotEmpty);
        expect(item.amount, greaterThan(0));
      }
      for (final step in recipe.steps) {
        expect(step.title.trim(), isNotEmpty);
        expect(step.body.trim(), isNotEmpty);
        expect(step.timeLabel.trim(), isNotEmpty);
        final seconds = step.timerSeconds;
        if (seconds != null) {
          expect(seconds, greaterThan(0));
        }
      }
      for (final tag in recipe.tags) {
        expect(vocabulary, contains(tag), reason: '${recipe.id} $tag');
        expect(tag, _canonicalKey(tag));
      }

      ingredientSignatures.add(names.join('|'));
      stepSignatures.add(recipe.steps.map((step) => step.title).join('|'));
    }

    expect(ingredientSignatures, hasLength(13));
    expect(stepSignatures, hasLength(13));
    expect(
      recipes.expand((recipe) => recipe.tags),
      containsAll(<String>['эрүүл', 'цагаан хоол']),
    );

    final shared = recipes
        .expand((recipe) => recipe.ingredients.map((item) => item.name))
        .toList();
    expect(shared.where((name) => name == 'сармис').length, greaterThan(1));
    expect(
      shared.where((name) => name == 'тахианы цээж').length,
      greaterThan(1),
    );
  });

  testWidgets('opening khuushuur shows its ingredients and no ListTile error', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'khuushuur');
    await tester.pumpAndSettle();

    final detail = find.byType(RecipeDetailScreen);
    expect(find.text('Хуушуурын гурил'), findsOneWidget);
    await _reveal(tester, find.textContaining('Гурилаа зуурах'), detail);
    expect(find.textContaining('Гурилаа зуурах'), findsOneWidget);
    expect(find.text('Феттучини гоймон'), findsNothing);
    expect(find.textContaining('Гоймон чанах'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stacked recipe overlays keep their own recipe', (tester) async {
    await usePhone(tester);
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'khuushuur');
    await tester.pumpAndSettle();
    router.open(MogoPlace.recipe, recipeId: 'salmon');
    await tester.pumpAndSettle();

    expect(find.text('Хуушуурын гурил'), findsOneWidget);
    expect(find.text('Салмон загасны филе'), findsOneWidget);
    expect(find.text('Феттучини гоймон'), findsNothing);

    router.pop();
    await tester.pumpAndSettle();

    expect(find.text('Салмон загасны филе'), findsNothing);
    expect(find.text('Хуушуурын гурил'), findsOneWidget);
    await _reveal(
      tester,
      find.textContaining('Гурилаа зуурах'),
      find.byType(RecipeDetailScreen),
    );
    expect(find.textContaining('Гурилаа зуурах'), findsOneWidget);
    expect(find.textContaining('Гоймон чанах'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _reveal(WidgetTester tester, Finder target, Finder scope) {
  final scrollable = find.descendant(
    of: scope,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ),
  );
  return tester.scrollUntilVisible(target, 400, scrollable: scrollable);
}

String _canonicalKey(String value) {
  final collapsed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  return collapsed.toLowerCase();
}
