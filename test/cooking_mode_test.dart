import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/cooking/presentation/cooking_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';

void main() {
  Future<void> usePhone(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets('cooking starts at step 1 and the timer follows the step', (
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

    await _reveal(
      tester,
      find.text('Хоол хийж эхлэх'),
      find.byType(RecipeDetailScreen),
    );
    await tester.tap(find.text('Хоол хийж эхлэх'));
    await tester.pumpAndSettle();

    final recipe = MogoDemo.byId('khuushuur');
    final first = recipe.steps.first;
    final second = recipe.steps[1];
    expect(first.timerSeconds, 600);
    expect(second.timerSeconds, 300);

    expect(
      find.text('1 / ${recipe.steps.length} АЛХАМ · ${first.timeLabel}'),
      findsOneWidget,
    );
    expect(find.text(first.title), findsWidgets);
    expect(find.text('10:00'), findsOneWidget);
    expect(find.text('${first.title} · таймер'), findsOneWidget);
    expect(find.text('Сармисны таймер'), findsNothing);
    expect(find.text(recipe.title), findsWidgets);

    await _reveal(
      tester,
      find.textContaining('Дараагийн алхам'),
      find.byType(CookingScreen),
    );
    await tester.tap(find.textContaining('Дараагийн алхам'));
    await tester.pumpAndSettle();

    expect(
      find.text('2 / ${recipe.steps.length} АЛХАМ · ${second.timeLabel}'),
      findsOneWidget,
    );
    expect(find.text(second.title), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);
    expect(find.text('${second.title} · таймер'), findsOneWidget);
    expect(find.text('10:00'), findsNothing);

    for (var guard = 0; guard < recipe.steps.length; guard++) {
      if (find.text('Дуусгах').evaluate().isNotEmpty) {
        break;
      }
      await _reveal(
        tester,
        find.textContaining('Дараагийн алхам'),
        find.byType(CookingScreen),
      );
      await tester.tap(find.textContaining('Дараагийн алхам'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Дуусгах'), findsOneWidget);

    await _reveal(tester, find.text('Дуусгах'), find.byType(CookingScreen));
    await tester.tap(find.text('Дуусгах'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Хоол хийх горим'), findsNothing);
    expect(find.text('Хоол бэлэн. Сайхан зооглоорой.'), findsOneWidget);

    final detailScroll = find.descendant(
      of: find.byType(RecipeDetailScreen),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    tester.state<ScrollableState>(detailScroll).position.jumpTo(0);
    await tester.pump();

    expect(find.text('Хуушуурын гурил'), findsOneWidget);
    expect(find.textContaining('Гоймон чанах'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('cooking on top of salmon does not fall back to pasta', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'salmon');
    await tester.pumpAndSettle();
    router.open(MogoPlace.cooking, recipeId: 'salmon');
    await tester.pumpAndSettle();

    final salmon = MogoDemo.byId('salmon');
    expect(find.text(salmon.steps.first.title), findsOneWidget);
    expect(
      find.text(
        '1 / ${salmon.steps.length} АЛХАМ · ${salmon.steps.first.timeLabel}',
      ),
      findsOneWidget,
    );
    expect(find.text('${salmon.steps.first.title} · таймер'), findsOneWidget);
    expect(find.text('02:00'), findsOneWidget);
    expect(find.text('Салмон загасны филе'), findsOneWidget);
    expect(find.text('Гоймон чанах'), findsNothing);
    expect(find.text('Феттучини гоймон'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a finished timer is announced and cannot be started again', (
    tester,
  ) async {
    await usePhone(tester);
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.cooking, recipeId: 'pasta');
    await tester.pumpAndSettle();

    expect(find.text('01:00'), findsOneWidget);
    await tester.ensureVisible(find.text('Эхлүүлэх'));
    await tester.tap(find.text('Эхлүүлэх'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 60));

    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('Хугацаа дууслаа.'), findsOneWidget);
    expect(find.text('Дууссан'), findsOneWidget);
    expect(find.text('Эхлүүлэх'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(CookingScreen),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(CookingScreen),
        matching: find.byIcon(Icons.play_arrow_rounded),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Дууссан'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:00'), findsOneWidget);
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
