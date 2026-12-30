import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_store.dart';
import 'package:mogo/core/state/mogo_user_state.dart';
import 'package:mogo/features/pantry/presentation/add_ingredient_screen.dart';
import 'package:mogo/features/pantry/presentation/pantry_screen.dart';
import 'package:mogo/features/preferences/presentation/preferences_screen.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    MogoMemoryRepository? repository,
    double textScale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: repository ?? MogoMemoryRepository.seeded(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(
    WidgetTester tester,
    Finder target,
    Finder scope,
  ) async {
    final candidates = find.descendant(
      of: scope,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    final widgets = tester.widgetList<Scrollable>(candidates).toList();
    expect(widgets, isNotEmpty, reason: 'No vertical scrollable in $scope');
    var chosen = widgets.first;
    var bestExtent = -1.0;
    for (final widget in widgets) {
      final extent = tester
          .state<ScrollableState>(find.byWidget(widget))
          .position
          .maxScrollExtent;
      if (extent >= bestExtent) {
        bestExtent = extent;
        chosen = widget;
      }
    }
    final scrollable = find.byWidget(chosen);
    await tester.scrollUntilVisible(target, 400, scrollable: scrollable);
    if (tester.getTopLeft(target).dy > 520) {
      await tester.drag(scrollable, const Offset(0, -180));
      await tester.pumpAndSettle();
    }
  }

  Future<void> openPantry(WidgetTester tester) async {
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.pantry, showNav: true);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a pantry name with a large number still saves the typed amount',
    (tester) async {
      await pumpApp(tester);
      await openPantry(tester);
      await scrollTo(
        tester,
        find.text('Орц шинээр нэмэх'),
        find.byType(PantryScreen),
      );
      await tester.tap(find.text('Орц шинээр нэмэх'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Гурил 200000');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await scrollTo(
        tester,
        find.text('Гал тогоонд нэмэх'),
        find.byType(AddIngredientScreen),
      );
      await tester.tap(find.text('Гал тогоонд нэмэх'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('Гурил 200000 · 500 г · Хөргөгч нэмэгдлээ.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      final store = MogoStoreScope.of(tester.element(find.byType(MogoShell)));
      expect(store.pantryHas('гурил 200000'), isTrue);
      expect(
        store.pantry.firstWhere((item) => item.name == 'гурил 200000').detail,
        startsWith('500 г'),
      );
    },
  );

  testWidgets('the 51st avoid item is blocked with a Mongolian hint', (
    tester,
  ) async {
    final repository = MogoMemoryRepository.seeded();
    await repository.savePreferences(
      MogoPreferences(avoid: <String>[for (var i = 0; i < 50; i++) 'орц$i']),
    );
    await pumpApp(tester, repository: repository);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Профайл засах'));
    await tester.pumpAndSettle();
    expect(find.byType(PreferencesScreen), findsOneWidget);
    await scrollTo(
      tester,
      find.text(MogoCopy.avoidLimitHint),
      find.byType(PreferencesScreen),
    );
    expect(find.byKey(const Key('avoid-limit-hint')), findsOneWidget);
    expect(find.text(MogoCopy.avoidLimitHint), findsOneWidget);
    final add = tester.widget<IconButton>(find.byKey(const Key('avoid-add')));
    expect(add.onPressed, isNull);
    await scrollTo(
      tester,
      find.text('Сонголтыг хадгалах'),
      find.byType(PreferencesScreen),
    );
    await tester.tap(find.text('Сонголтыг хадгалах'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Хоолны сонголт хадгалагдлаа.'), findsOneWidget);
    await tester.pumpAndSettle();
    final store = MogoStoreScope.of(tester.element(find.byType(MogoShell)));
    expect(store.preferences.avoid, hasLength(50));
  });

  testWidgets('Mongolian field errors wrap on a compact scaled screen', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(320, 568), textScale: 1.3);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.addIngredient);
    await tester.pumpAndSettle();
    final nameField = tester.widget<TextField>(find.byType(TextField));
    expect(nameField.decoration?.errorMaxLines, 6);
    nameField.controller!.text = 'а' * 81;
    await scrollTo(
      tester,
      find.text('Гал тогоонд нэмэх'),
      find.byType(AddIngredientScreen),
    );
    final addButton = find.widgetWithText(FilledButton, 'Гал тогоонд нэмэх');
    await tester.ensureVisible(addButton);
    await tester.pumpAndSettle();
    tester.widget<FilledButton>(addButton).onPressed!();
    await tester.pumpAndSettle();
    final addScrollable = find
        .descendant(
          of: find.byType(AddIngredientScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    tester.state<ScrollableState>(addScrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.pantryNameTooLong), findsOneWidget);
    final pantryError = tester.renderObject<RenderParagraph>(
      find.text(MogoCopy.pantryNameTooLong),
    );
    expect(pantryError.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);

    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.preferences);
    await tester.pumpAndSettle();
    final avoidFinder = find.descendant(
      of: find.byType(PreferencesScreen),
      matching: find.byType(TextField),
    );
    await scrollTo(tester, avoidFinder, find.byType(PreferencesScreen));
    final avoidField = tester.widget<TextField>(avoidFinder);
    avoidField.controller!.text = 'б' * 81;
    await scrollTo(
      tester,
      find.byKey(const Key('avoid-add')),
      find.byType(PreferencesScreen),
    );
    tester.widget<IconButton>(find.byKey(const Key('avoid-add'))).onPressed!();
    await tester.pumpAndSettle();
    const avoidError = 'Зайлсхийх орц 1-ээс 80 тэмдэгт байна.';
    await scrollTo(
      tester,
      find.byKey(const Key('avoid-error')),
      find.byType(PreferencesScreen),
    );
    expect(find.text(avoidError), findsOneWidget);
    final preferencesError = tester.renderObject<RenderParagraph>(
      find.text(avoidError),
    );
    expect(preferencesError.didExceedMaxLines, isFalse);
    expect(preferencesError.maxLines, isNull);
    expect(tester.takeException(), isNull);
  });
}
