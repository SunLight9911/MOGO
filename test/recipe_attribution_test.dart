import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/features/catalog/mogo_recipe_catalog.dart';
import 'package:mogo/features/catalog/recipe_tile.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';
import 'package:mogo/features/profile/presentation/recipe_sources_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';
import 'package:mogo/features/recipe/recipe_attribution.dart';
import 'package:mogo/features/search/presentation/search_screen.dart';
import 'package:mogo/shared/widgets/media/mogo_photo.dart';

void main() {
  final recipes = MogoRecipeCatalog.parse(
    File('content/recipes/recipes.json').readAsStringSync(),
  );

  Future<void> pumpCatalog(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a CC recipe and a MOGO original show their attribution', (
    tester,
  ) async {
    await pumpCatalog(tester);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));

    router.open(MogoPlace.recipe, recipeId: 'spaghetticarbonara');
    await tester.pumpAndSettle();
    final detail = find.byType(RecipeDetailScreen);
    await tester.scrollUntilVisible(
      find.text(mogoAdaptedNote),
      300,
      scrollable: find.descendant(
        of: detail,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      ),
    );
    expect(find.text('Cookbook:Spaghetti alla Carbonara'), findsOneWidget);
    expect(find.text('Зохиогч: Wikibooks contributors'), findsOneWidget);
    expect(find.text('Лиценз: CC BY-SA 4.0'), findsOneWidget);
    expect(find.text(mogoAdaptedNote), findsOneWidget);
    expect(find.text(mogoOriginalLabel), findsNothing);
    expect(tester.takeException(), isNull);

    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(find.text(mogoOriginalLabel), findsOneWidget);
    expect(find.text(mogoAdaptedNote), findsNothing);
    expect(find.text('Wikibooks contributors'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile lists the CC BY-SA sources', (tester) async {
    await pumpCatalog(tester);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();

    final link = find.text(mogoSourcesTitle);
    await tester.scrollUntilVisible(
      link,
      300,
      scrollable: find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(link);
    await tester.pumpAndSettle();

    expect(find.byType(RecipeSourcesScreen), findsOneWidget);
    expect(find.text('Карбонара спагетти'), findsOneWidget);
    expect(find.text('Cookbook:Spaghetti alla Carbonara'), findsOneWidget);
    expect(find.text('Зохиогч: Wikibooks contributors'), findsWidgets);
    expect(find.text('Лиценз: CC BY-SA 4.0'), findsWidgets);
    expect(find.text('орчуулж найруулсан'), findsWidgets);
    expect(find.text(mogoOriginalLabel), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Буцах'));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeSourcesScreen), findsNothing);
  });

  testWidgets('a null or empty recipe image paints a plate', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            SizedBox(height: 80, width: 80, child: MogoPhoto(url: null)),
            SizedBox(height: 80, width: 80, child: MogoPhoto(url: '')),
            SizedBox(height: 80, width: 80, child: MogoPhoto(url: '   ')),
          ],
        ),
      ),
    );

    expect(find.byIcon(Icons.restaurant_rounded), findsNWidgets(3));
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);

    await pumpCatalog(tester);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bantan');
    await tester.pumpAndSettle();

    final hero = find.descendant(
      of: find.byType(RecipeDetailScreen),
      matching: find.byType(MogoPhoto),
    );
    expect(hero, findsOneWidget);
    expect(tester.widget<MogoPhoto>(hero).url, isNull);
    expect(
      find.descendant(of: hero, matching: find.byType(Image)),
      findsNothing,
    );
    expect(
      find.descendant(of: hero, matching: find.byType(Icon)),
      findsWidgets,
    );

    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    final banshHero = find.descendant(
      of: find.byType(RecipeDetailScreen),
      matching: find.byType(MogoPhoto),
    );
    expect(
      tester.widget<MogoPhoto>(banshHero).url,
      'assets/images/recipes/bansh.webp',
    );
    expect(
      find.descendant(of: banshHero, matching: find.byType(Image)),
      findsOneWidget,
    );

    router.pop();
    await tester.pumpAndSettle();
    final shell = MogoScope.of(tester.element(find.byType(MogoShell)));
    shell.open(MogoPlace.search, showNav: true);
    await tester.pumpAndSettle();

    expect(find.byType(RecipeTile), findsWidgets);
    expect(find.byType(Image), findsWidgets);
    expect(tester.takeException(), isNull);

    final banshTile = find.descendant(
      of: find.byType(SearchScreen),
      matching: find.widgetWithText(RecipeTile, 'Банш'),
    );
    await tester.enterText(find.byType(TextField), 'Банш');
    await tester.pumpAndSettle();
    expect(banshTile, findsOneWidget);

    await tester.tap(find.text('< 25 мин'));
    await tester.pumpAndSettle();
    expect(banshTile, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
