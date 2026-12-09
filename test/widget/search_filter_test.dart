import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/search/presentation/search_screen.dart';

import '../support/pump_app.dart';

void main() {
  Future<void> pumpSearch(WidgetTester tester) async {
    // Tall enough that every result tile is built. A phone-height list only
    // mounts the first row, so later titles would look missing.
    await pumpScreen(tester, const SearchScreen(), size: const Size(600, 4000));
  }

  Future<void> setQuery(WidgetTester tester, String query) async {
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
  }

  Future<void> tapChoice(WidgetTester tester, String label) async {
    final finder = find.widgetWithText(ChoiceChip, label);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  void expectResultCount(int count) {
    expect(find.text('Хайлтын илэрц ($count жор)'), findsOneWidget);
  }

  void expectTitles(Iterable<String> titles) {
    for (final title in titles) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
  }

  void expectAbsent(Iterable<String> titles) {
    for (final title in titles) {
      expect(find.text(title), findsNothing, reason: title);
    }
  }

  String titleOf(String id) => MogoDemo.byId(id).title;

  final pastaTitles = <String>[
    titleOf('pasta'),
    titleOf('pesto'),
    titleOf('seafood'),
  ];

  testWidgets('default query Паста matches title text only', (tester) async {
    await pumpSearch(tester);

    expect(find.text('Хайлт'), findsOneWidget);
    expectResultCount(3);
    expectTitles(pastaTitles);
    expectAbsent(<String>[
      titleOf('mushroom'),
      titleOf('salmon'),
      titleOf('buuz'),
    ]);
    expect(find.textContaining('олсонгүй'), findsNothing);
  });

  testWidgets('query match is case-insensitive across title, cuisine, meal', (
    tester,
  ) async {
    await pumpSearch(tester);

    await setQuery(tester, 'ПАСТА');
    expectResultCount(3);
    expectTitles(pastaTitles);

    await setQuery(tester, 'итали');
    expectResultCount(4);
    expectTitles(<String>[
      titleOf('pasta'),
      titleOf('pesto'),
      titleOf('seafood'),
      titleOf('mushroom'),
    ]);

    await setQuery(tester, 'амттан');
    expectResultCount(1);
    expectTitles(<String>[titleOf('cake')]);
  });

  testWidgets('blurb text is not part of the filter', (tester) async {
    await pumpSearch(tester);
    await setQuery(tester, 'базилик');

    expectResultCount(0);
    expect(
      find.text('Хайж буй жороо олсонгүй. MOGO AI тогоочоос асууж болно.'),
      findsOneWidget,
    );
    expectAbsent(<String>[titleOf('pasta')]);
  });

  testWidgets('quick filters narrow minutes and level, and two do not', (
    tester,
  ) async {
    await pumpSearch(tester);
    await setQuery(tester, '');
    expectResultCount(MogoDemo.recipes.length);

    await tapChoice(tester, '< 25 мин');
    expectResultCount(7);
    expectTitles(<String>[
      titleOf('khuushuur'),
      titleOf('noodles'),
      titleOf('avocado'),
      titleOf('salmon'),
      titleOf('pesto'),
      titleOf('mushroom'),
      titleOf('eggs'),
    ]);
    expectAbsent(<String>[
      titleOf('pasta'),
      titleOf('teriyaki'),
      titleOf('seafood'),
      titleOf('buuz'),
      titleOf('cake'),
      titleOf('soup'),
    ]);

    await setQuery(tester, 'Паста');
    await tapChoice(tester, 'Хялбар жор');
    expectResultCount(1);
    expectTitles(<String>[titleOf('pasta')]);
    expectAbsent(<String>[titleOf('pesto'), titleOf('seafood')]);

    await setQuery(tester, '');
    await tapChoice(tester, 'Гэрт байгаа орцоор');
    expectResultCount(MogoDemo.recipes.length);

    await tapChoice(tester, 'Бүгд');
    expectResultCount(MogoDemo.recipes.length);
  });

  testWidgets('recent chips replace the query and clear resets it', (
    tester,
  ) async {
    await pumpSearch(tester);

    final buuz = find.widgetWithText(ActionChip, 'Бууз');
    await tester.ensureVisible(buuz);
    await tester.tap(buuz);
    await tester.pumpAndSettle();
    expectResultCount(1);
    expectTitles(<String>[titleOf('buuz')]);

    final creamy = find.widgetWithText(ActionChip, 'Creamy pasta');
    await tester.ensureVisible(creamy);
    await tester.tap(creamy);
    await tester.pumpAndSettle();
    expectResultCount(0);
    expect(find.textContaining('олсонгүй'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Арилгах'));
    await tester.tap(find.byTooltip('Арилгах'));
    await tester.pumpAndSettle();
    expectResultCount(MogoDemo.recipes.length);
  });
}
