import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/recipe/mogo_amount_label.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';

void main() {
  test('card minutes equal the sum of step timers', () {
    final labeled = RegExp(r'^(\d+) мин$');
    for (final recipe in MogoDemo.recipes) {
      var seconds = 0;
      for (final step in recipe.steps) {
        final match = labeled.firstMatch(step.timeLabel);
        if (match == null) {
          expect(step.timeLabel, 'Бэлэн', reason: '${recipe.id} ${step.title}');
          expect(step.timerSeconds, isNull, reason: step.title);
          continue;
        }
        final minutes = int.parse(match.group(1)!);
        expect(
          step.timerSeconds,
          minutes * 60,
          reason: '${recipe.id} ${step.title}',
        );
        seconds += step.timerSeconds!;
      }
      expect(recipe.minutes, (seconds / 60).round(), reason: recipe.id);
      if (recipe.tags.contains('хурдан')) {
        expect(
          recipe.minutes,
          lessThanOrEqualTo(MogoDemo.quickMinutes),
          reason: recipe.id,
        );
      }
    }

    final khuushuur = MogoDemo.byId('khuushuur');
    final buuz = MogoDemo.byId('buuz');
    expect(khuushuur.minutes, 29);
    expect(buuz.minutes, 63);
    expect(buuz.steps.last.title, 'Амрааж өгөх');
    expect(buuz.steps.last.timerSeconds, 120);
    expect(buuz.steps.last.timeLabel, '2 мин');
    expect(khuushuur.tags, isNot(contains('хурдан')));
    expect(khuushuur.steps.first.body, contains('10 минут'));
    expect(khuushuur.steps.first.timerSeconds, 600);
    expect(buuz.steps.first.body, contains('20 минут'));
    expect(buuz.steps.first.timerSeconds, 1200);
  });

  test('khuushuur and buuz flour share one canonical key', () {
    final khuushuurFlour = MogoDemo.byId('khuushuur').ingredients
        .firstWhere((item) => item.label == 'Хуушуурын гурил');
    final buuzFlour = MogoDemo.byId('buuz').ingredients
        .firstWhere((item) => item.label == 'Буузны гурил');

    expect(khuushuurFlour.name, 'гурил');
    expect(buuzFlour.name, khuushuurFlour.name);
    expect(
      MogoDemo.recipes
          .expand((recipe) => recipe.ingredients)
          .where((item) => item.label.contains('гурил')),
      everyElement(
        isA<MogoIngredient>().having((item) => item.name, 'name', 'гурил'),
      ),
    );
  });

  test('a positive scaled amount is never labeled 0', () {
    expect(MogoAmountLabel.format(2), '2');
    expect(MogoAmountLabel.format(1.2), '1');
    expect(MogoAmountLabel.format(0.5), '0.5');
    expect(MogoAmountLabel.format(0.25), '0.25');
    expect(MogoAmountLabel.format(0.004), '<1');
    expect(MogoAmountLabel.format(0), '0');
    expect(MogoAmountLabel.line(0.004, 'халбага'), 'чимх');
    expect(MogoAmountLabel.line(0.004, 'чимх'), 'чимх');
    expect(MogoAmountLabel.line(0.004, 'г'), 'бага зэрэг');
    expect(MogoAmountLabel.line(0.5, 'хумс'), '1 хумс');
    expect(MogoAmountLabel.line(0.25, 'халбага'), '¼ халбага');
    expect(MogoAmountLabel.line(0.5, 'ш'), '1 ш');
    expect(MogoAmountLabel.line(1.5, 'ш'), '2 ш');
    expect(
      MogoAmountLabel.line(0.25, 'халбага', name: 'давс'),
      'амтлах хэмжээгээр',
    );

    for (final recipe in MogoDemo.recipes) {
      for (var servings = 1; servings <= 8; servings++) {
        final factor = servings / recipe.baseServings;
        for (final item in recipe.ingredients) {
          final scaled = item.amount * factor;
          if (scaled <= 0) {
            continue;
          }
          expect(
            MogoAmountLabel.format(scaled),
            isNot('0'),
            reason: '${recipe.id} ${item.name} x$servings',
          );
        }
      }
    }
  });

  testWidgets('lowering khuushuur to 1 serving keeps the salt visible', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'khuushuur');
    await tester.pumpAndSettle();

    final detail = find.byType(RecipeDetailScreen);
    final minus = find.descendant(
      of: detail,
      matching: find.byIcon(Icons.remove_rounded),
    );
    await tester.scrollUntilVisible(
      minus,
      400,
      scrollable: find.descendant(
        of: detail,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(minus);
      await tester.pump();
    }

    expect(find.text('1'), findsWidgets);
    expect(find.text('амтлах хэмжээгээр'), findsOneWidget);
    expect(find.text('1 ш'), findsOneWidget);
    expect(find.text('0.25 халбага'), findsNothing);
    expect(find.text('0.5 ш'), findsNothing);
    expect(find.text('0 халбага'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
