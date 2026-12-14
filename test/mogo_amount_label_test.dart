import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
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

  test('salt and spices read to taste, bell pepper stays counted', () {
    expect(
      MogoAmountLabel.line(1, 'халбага', name: 'давс'),
      'амтлах хэмжээгээр',
    );
    expect(
      MogoAmountLabel.line(0.25, 'чимх', name: 'хар чинжүү'),
      'амтлах хэмжээгээр',
    );
    expect(
      MogoAmountLabel.line(1, 'халбага', name: 'зира'),
      'амтлах хэмжээгээр',
    );
    expect(
      MogoAmountLabel.line(1.5, 'халбага', name: 'паприка'),
      'амтлах хэмжээгээр',
    );
    expect(MogoAmountLabel.line(1.5, 'ш', name: 'амтат чинжүү'), '2 ш');
    expect(MogoAmountLabel.line(4, 'ш', name: 'хатаасан чинжүү'), '4 ш');
  });

  test('grams and millilitres stay numeric and a positive amount is not 0', () {
    expect(MogoAmountLabel.format(2), '2');
    expect(MogoAmountLabel.format(1.2), '1');
    expect(MogoAmountLabel.format(0.5), '0.5');
    expect(MogoAmountLabel.format(0.25), '0.25');
    expect(MogoAmountLabel.format(0.004), '<1');
    expect(MogoAmountLabel.format(0), '0');
    expect(MogoAmountLabel.line(0.004, 'г'), '<1 г');
    expect(MogoAmountLabel.line(0.5, 'мл'), '0.5 мл');
    expect(MogoAmountLabel.line(100, 'г'), '100 г');
    expect(MogoAmountLabel.line(0.004, 'г'), isNot('0 г'));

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
    await tester.pumpWidget(const MogoApp(skipOnboarding: true));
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
  expect(
    RegExp(r'\d+\.\d+\s*ш').hasMatch(text),
    isFalse,
    reason: '$reason: $text',
  );
}
