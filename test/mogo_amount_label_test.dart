import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/recipe/mogo_amount_label.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';

void main() {
  test('pieces are whole numbers and at least 1', () {
    expect(MogoAmountLabel.line(0.5, 'ш'), '1 ш');
    expect(MogoAmountLabel.line(1.5, 'ш'), '2 ш');
    expect(MogoAmountLabel.line(0.4, 'ш'), '1 ш');
    expect(MogoAmountLabel.line(1.2, 'ш'), '1 ш');
    expect(MogoAmountLabel.line(2.5, 'ш'), '3 ш');
    expect(MogoAmountLabel.line(2, 'ш'), '2 ш');
    expect(MogoAmountLabel.line(8, 'ш'), '8 ш');
  });

  test('spoons and cups use quarter glyphs and a pinch below ¼', () {
    expect(MogoAmountLabel.line(0.25, 'халбага'), '¼ халбага');
    expect(MogoAmountLabel.line(0.5, 'халбага'), '½ халбага');
    expect(MogoAmountLabel.line(0.75, 'халбага'), '¾ халбага');
    expect(MogoAmountLabel.line(1, 'халбага'), '1 халбага');
    expect(MogoAmountLabel.line(1.25, 'халбага'), '1¼ халбага');
    expect(MogoAmountLabel.line(1.5, 'халбага'), '1½ халбага');
    expect(MogoAmountLabel.line(2.75, 'аяга'), '2¾ аяга');
    expect(MogoAmountLabel.line(0.5, 'цайны халбага'), '½ цайны халбага');
    expect(MogoAmountLabel.line(0.2, 'халбага'), 'чимх');
    expect(MogoAmountLabel.line(0.004, 'халбага'), 'чимх');
    expect(MogoAmountLabel.line(0.004, 'аяга'), 'чимх');
    expect(MogoAmountLabel.line(0.004, 'чимх'), 'чимх');
    expect(MogoAmountLabel.line(1, 'чимх'), '1 чимх');
    expect(MogoAmountLabel.line(0.5, 'халбага').contains('0.5'), isFalse);
    expect(MogoAmountLabel.line(0.25, 'аяга').contains('0.25'), isFalse);
  });

  test('salt and black pepper are to taste only up to half a spoon', () {
    expect(
      MogoAmountLabel.line(0.5, 'халбага', name: 'давс'),
      'амтлах хэмжээгээр',
    );
    expect(MogoAmountLabel.line(0.75, 'халбага', name: 'давс'), '¾ халбага');
    expect(MogoAmountLabel.line(1, 'халбага', name: 'давс'), '1 халбага');
    expect(
      MogoAmountLabel.line(0.25, 'халбага', name: 'хар перец'),
      'амтлах хэмжээгээр',
    );
    expect(
      MogoAmountLabel.line(1, 'чимх', name: 'хар чинжүү'),
      'амтлах хэмжээгээр',
    );
    expect(MogoAmountLabel.line(1, 'халбага', name: 'зира'), '1 халбага');
    expect(MogoAmountLabel.line(1.5, 'халбага', name: 'паприка'), '1½ халбага');
    expect(MogoAmountLabel.line(1, 'чимх', name: 'шанцай'), '1 чимх');
    expect(MogoAmountLabel.line(1, 'халбага', name: 'орегано'), '1 халбага');
    expect(MogoAmountLabel.line(1, 'чимх', name: 'задь'), '1 чимх');
    expect(MogoAmountLabel.line(15, 'г', name: 'карри нунтаг'), '15 г');
    expect(MogoAmountLabel.line(2, 'ш', name: 'лаврын навч'), '2 ш');
    expect(MogoAmountLabel.line(1.5, 'ш', name: 'амтат чинжүү'), '2 ш');
    expect(MogoAmountLabel.line(4, 'ш', name: 'хатаасан чинжүү'), '4 ш');
  });

  test('dough salt above half a spoon stays a numbered spoon', () {
    final dough = MogoDemo.recipes.where((recipe) {
      final title = recipe.title;
      return recipe.id == 'khuushuur' ||
          recipe.id == 'buuz' ||
          title.contains('ул боов') ||
          title.contains('боорцог') ||
          title.contains('пицца') ||
          title.contains('талх');
    });
    expect(
      dough.map((recipe) => recipe.id),
      containsAll(<String>['khuushuur', 'buuz']),
    );

    var checked = 0;
    for (final recipe in dough) {
      for (final item in recipe.ingredients) {
        if (item.name != 'давс' || item.unit != 'халбага') {
          continue;
        }
        for (var servings = 1; servings <= 8; servings++) {
          final scaled = item.amount * servings / recipe.baseServings;
          final text = MogoAmountLabel.line(scaled, item.unit, name: item.name);
          if (scaled > 0.5 + 1e-9) {
            checked++;
            expect(
              text,
              isNot('амтлах хэмжээгээр'),
              reason: '${recipe.id} x$servings $scaled',
            );
            expect(
              text,
              contains('халбага'),
              reason: '${recipe.id} x$servings',
            );
            expect(text.contains('0.25'), isFalse);
            expect(text.contains('0.5'), isFalse);
          }
        }
      }
    }
    expect(checked, greaterThan(0));
  });

  test('content recipe amounts never show a decimal at servings 1..8', () {
    expect(MogoAmountLabel.line(0.33, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(0.67, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(0.75, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(0.25, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.5, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.83, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.63, 'мл'), 'бага зэрэг');

    final decoded = jsonDecode(
      File('content/recipes/recipes.json').readAsStringSync(),
    ) as List<dynamic>;
    for (final raw in decoded) {
      final recipe = raw as Map<String, dynamic>;
      final base = (recipe['baseServings'] as num).toDouble();
      final ingredients = recipe['ingredients'] as List<dynamic>;
      for (final rawIngredient in ingredients) {
        final item = rawIngredient as Map<String, dynamic>;
        final amount = (item['amount'] as num).toDouble();
        if (amount <= 0) {
          continue;
        }
        final unit = item['unit'] as String;
        final name = item['name'] as String;
        for (var servings = 1; servings <= 8; servings++) {
          final text = MogoAmountLabel.line(
            amount * servings / base,
            unit,
            name: name,
          );
          expectCleanAmount(text, '${recipe['id']} $name x$servings');
        }
      }
    }
  });

  test('grams and millilitres stay numeric and a positive amount is not 0', () {
    expect(MogoAmountLabel.format(2), '2');
    expect(MogoAmountLabel.format(1.2), '1');
    expect(MogoAmountLabel.format(0.5), '0.5');
    expect(MogoAmountLabel.format(0.25), '0.25');
    expect(MogoAmountLabel.format(0.004), '<1');
    expect(MogoAmountLabel.format(0), '0');
    expect(MogoAmountLabel.line(0.004, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.25, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.5, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.83, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.63, 'мл'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.5, 'мл'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.33, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(0.67, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(0.75, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(1.5, 'хумс'), '2 хумс');
    expect(MogoAmountLabel.line(0.5, 'зүсэм'), '1 зүсэм');
    expect(MogoAmountLabel.line(1.2, 'г'), '1 г');
    expect(MogoAmountLabel.line(2.5, 'мл'), '3 мл');
    expect(MogoAmountLabel.line(100, 'г'), '100 г');
    expect(MogoAmountLabel.line(0.004, 'г'), isNot('0 г'));
    expect(MogoAmountLabel.line(0.004, 'г'), isNot('<1 г'));

    for (final recipe in MogoDemo.recipes) {
      for (var servings = 1; servings <= 8; servings++) {
        final factor = servings / recipe.baseServings;
        for (final item in recipe.ingredients) {
          final scaled = item.amount * factor;
          if (scaled <= 0) {
            continue;
          }
          final text = MogoAmountLabel.line(scaled, item.unit, name: item.name);
          expectCleanAmount(text, '${recipe.id} ${item.name} x$servings');
        }
      }
    }
  });

  testWidgets('every recipe at servings 1 through 8 hides bad amounts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 2800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    for (final recipe in MogoDemo.recipes) {
      router.open(MogoPlace.recipe, recipeId: recipe.id);
      await tester.pumpAndSettle();

      final detail = find.byType(RecipeDetailScreen);
      expect(detail, findsOneWidget);
      final scrollable = find.descendant(
        of: detail,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      );

      Future<void> tapServings(String tooltip) async {
        final button = find.descendant(
          of: detail,
          matching: find.byTooltip(tooltip),
        );
        await tester.scrollUntilVisible(button, 400, scrollable: scrollable);
        await tester.tap(button);
        await tester.pump();
      }

      for (var step = recipe.baseServings; step > 1; step--) {
        await tapServings('Порц хасах');
      }

      for (var servings = 1; servings <= 8; servings++) {
        for (final item in recipe.ingredients) {
          final tileFinder = find.descendant(
            of: detail,
            matching: find.widgetWithText(CheckboxListTile, item.label),
          );
          await tester.scrollUntilVisible(
            tileFinder,
            320,
            scrollable: scrollable,
          );
          final tile = tester.widget<CheckboxListTile>(tileFinder);
          final amount = (tile.secondary! as Text).data!;
          expectCleanAmount(amount, '${recipe.id} ${item.label} x$servings');
          expect(
            amount,
            MogoAmountLabel.line(
              item.amount * servings / recipe.baseServings,
              item.unit,
              name: item.name,
            ),
            reason: '${recipe.id} ${item.label} x$servings',
          );
        }
        if (servings < 8) {
          await tapServings('Порц нэмэх');
        }
      }

      router.pop();
      await tester.pumpAndSettle();
    }
  });
}

/// «0 » is a zero quantity («0 г»), not the zero inside «100 г».
void expectCleanAmount(String text, String reason) {
  expect(
    RegExp(r'(?<!\d)0 ').hasMatch(text),
    isFalse,
    reason: '$reason showed a zero amount: $text',
  );
  expect(text.contains('0.5 ш'), isFalse, reason: '$reason: $text');
  expect(text.contains('0.25'), isFalse, reason: '$reason: $text');
  expect(text.contains('<1'), isFalse, reason: '$reason: $text');
  expect(
    RegExp(r'\d+\.\d+').hasMatch(text),
    isFalse,
    reason: '$reason decimal: $text',
  );
  expect(
    RegExp(r'\d+\.\d+\s*хумс').hasMatch(text),
    isFalse,
    reason: '$reason: $text',
  );
}
