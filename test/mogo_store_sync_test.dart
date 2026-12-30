import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_store.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/features/catalog/recipe_tile.dart';
import 'package:mogo/features/discover/presentation/discover_screen.dart';
import 'package:mogo/features/grocery/presentation/grocery_screen.dart';
import 'package:mogo/features/home/presentation/home_screen.dart';
import 'package:mogo/features/pantry/presentation/add_ingredient_screen.dart';
import 'package:mogo/features/pantry/presentation/pantry_screen.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';
import 'package:mogo/features/preferences/presentation/preferences_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';
import 'package:mogo/features/search/presentation/search_screen.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = MogoMemoryRepository.seeded();
    await repository.saveFavorites(<String>{
      for (final recipe in MogoDemo.recipes)
        if (recipe.favorite) recipe.id,
    });
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: repository),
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
    // Bottom navigation covers the last ~80 px, so lift a low target.
    if (tester.getTopLeft(target).dy > 620) {
      await tester.drag(scrollable, const Offset(0, -180));
      await tester.pumpAndSettle();
    }
  }

  Finder heart(Finder tile, String label) {
    return find.descendant(of: tile, matching: find.bySemanticsLabel(label));
  }

  testWidgets(
    'tile heart toggles favorites across home, search, and discover',
    (tester) async {
      await pumpApp(tester);
      const title = 'Монгол хуушуур & ногоон цай';

      final tile = find.widgetWithText(RecipeTile, title);
      await scrollTo(tester, find.text(title), find.byType(HomeScreen));
      expect(heart(tile, MogoCopy.addFavorite), findsOneWidget);
      expect(
        heart(
          find.widgetWithText(RecipeTile, 'Байцаа, тахиатай шарсан гоймон'),
          MogoCopy.removeFavorite,
        ),
        findsOneWidget,
      );

      await tester.tap(heart(tile, MogoCopy.addFavorite));
      await tester.pumpAndSettle();

      final router = MogoScope.of(tester.element(find.byType(MogoShell)));
      expect(router.stack, isEmpty);
      expect(find.byType(RecipeDetailScreen), findsNothing);
      expect(heart(tile, MogoCopy.removeFavorite), findsOneWidget);

      await tester.tap(find.byTooltip('Хайх'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Арилгах'));
      await tester.pumpAndSettle();
      final searched = find.descendant(
        of: find.byType(SearchScreen),
        matching: find.widgetWithText(RecipeTile, title),
      );
      await scrollTo(tester, searched, find.byType(SearchScreen));
      expect(heart(searched, MogoCopy.removeFavorite), findsOneWidget);

      await tester.tap(find.byTooltip('Буцах'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MogoTab.discover.navKey));
      await tester.pumpAndSettle();
      expect(find.text('Миний дуртай'), findsOneWidget);
      final saved = find.widgetWithText(RecipeTile, title);
      await scrollTo(tester, saved, find.byType(DiscoverScreen));
      expect(saved, findsOneWidget);

      await tester.tap(find.byKey(MogoTab.profile.navKey));
      await tester.pumpAndSettle();
      await scrollTo(
        tester,
        find.text('8 хадгалсан жор'),
        find.byType(ProfileScreen),
      );
      expect(find.text('8 хадгалсан жор'), findsOneWidget);

      await tester.tap(find.byKey(MogoTab.discover.navKey));
      await tester.pumpAndSettle();
      final stillSaved = find.widgetWithText(RecipeTile, title);
      await scrollTo(tester, stillSaved, find.byType(DiscoverScreen));
      await tester.tap(heart(stillSaved, MogoCopy.removeFavorite));
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailScreen), findsNothing);
      final discoverRouter = MogoScope.of(
        tester.element(find.byType(MogoShell)),
      );
      expect(discoverRouter.tabIndex, MogoTabIndex.discover);
      expect(discoverRouter.stack, isEmpty);
      expect(find.text(title), findsNothing);

      await tester.tap(find.byKey(MogoTab.profile.navKey));
      await tester.pumpAndSettle();
      await scrollTo(
        tester,
        find.text('7 хадгалсан жор'),
        find.byType(ProfileScreen),
      );
      expect(find.text('7 хадгалсан жор'), findsOneWidget);
    },
  );

  testWidgets('salmon bookmark follows store favorites', (tester) async {
    await pumpApp(tester);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'salmon');
    await tester.pumpAndSettle();

    expect(find.byTooltip('Хадгалснаас хасах'), findsOneWidget);
    await tester.tap(find.byTooltip('Хадгалснаас хасах'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Хадгалах'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Шарсан салмон загас'), findsNothing);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.text('6 хадгалсан жор'),
      find.byType(ProfileScreen),
    );
    expect(find.text('6 хадгалсан жор'), findsOneWidget);

    router.open(MogoPlace.recipe, recipeId: 'salmon');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Хадгалах'), findsOneWidget);
    await tester.tap(find.byTooltip('Хадгалах'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Хадгалснаас хасах'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Хайх'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Арилгах'));
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(RecipeTile, 'Шарсан салмон загас');
    await scrollTo(tester, tile, find.byType(SearchScreen));
    expect(heart(tile, MogoCopy.removeFavorite), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Миний дуртай'), findsOneWidget);
    await scrollTo(
      tester,
      find.text('Шарсан салмон загас'),
      find.byType(DiscoverScreen),
    );
    expect(find.text('Шарсан салмон загас'), findsWidgets);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.text('7 хадгалсан жор'),
      find.byType(ProfileScreen),
    );
    expect(find.text('7 хадгалсан жор'), findsOneWidget);
  });

  testWidgets('recipe ready marks come from the pantry', (tester) async {
    await pumpApp(tester);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    final store = MogoStoreScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'eggs');
    await tester.pumpAndSettle();

    Future<bool?> valueOf(String label) async {
      final scrollables = tester.widgetList<Scrollable>(
        find.descendant(
          of: find.byType(RecipeDetailScreen),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          ),
        ),
      );
      for (final widget in scrollables) {
        final position = tester
            .state<ScrollableState>(find.byWidget(widget))
            .position;
        for (
          var offset = 0.0;
          offset <= position.maxScrollExtent;
          offset += 240
        ) {
          position.jumpTo(offset);
          await tester.pump();
          final matches = tester
              .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
              .where(
                (tile) =>
                    tile.title is Text && (tile.title! as Text).data == label,
              );
          if (matches.isNotEmpty) {
            return matches.first.value;
          }
        }
      }
      fail('No checkbox labeled $label');
    }

    expect(await valueOf('Өндөг'), isTrue);
    expect(await valueOf('Болсон улаан лооль'), isFalse);
    expect(await valueOf('Бөөрөнхий сонгино'), isTrue);
    expect(await valueOf('Ургамлын тос'), isFalse);
    await scrollTo(
      tester,
      find.text('2 / 4 бэлэн'),
      find.byType(RecipeDetailScreen),
    );
    expect(find.text('2 / 4 бэлэн'), findsOneWidget);

    await tester.tap(
      find.widgetWithText(CheckboxListTile, 'Болсон улаан лооль'),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 / 4 бэлэн'), findsOneWidget);
    expect(find.text('8 орц бэлэн · 2 жор хийх боломжтой'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.recipe, recipeId: 'soup');
    await tester.pumpAndSettle();
    expect(find.text('Тахиа, бууцайтай өтгөн шөл'), findsOneWidget);
    expect(await valueOf('Төмс'), isFalse);
    expect(await valueOf('Тахианы цээж мах'), isTrue);
    expect(store.pantry, hasLength(8));

    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.recipe, recipeId: 'eggs');
    await tester.pumpAndSettle();
    expect(await valueOf('Болсон улаан лооль'), isFalse);
    expect(find.text('2 / 4 бэлэн'), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Өндөг'));
    await tester.pumpAndSettle();
    final add = find.text('Дутуу 3 орцыг сагсанд нэмэх');
    await scrollTo(tester, add, find.byType(RecipeDetailScreen));
    await tester.tap(add);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Дутуу 2 орцыг сагсанд нэмлээ.'), findsOneWidget);
    expect(store.pantryHas('өндөг'), isTrue);
    expect(store.pantry, hasLength(8));
    expect(
      store.grocery.any((item) => item.ingredientName == 'улаан лооль'),
      isTrue,
    );
    expect(
      store.grocery.where((item) => item.ingredientName == 'өндөг'),
      hasLength(1),
    );
  });

  testWidgets('grocery toast appears only after a row is added', (
    tester,
  ) async {
    await pumpApp(tester);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'eggs');
    await tester.pumpAndSettle();

    final add = find.text('Дутуу 2 орцыг сагсанд нэмэх');
    await scrollTo(tester, add, find.byType(RecipeDetailScreen));
    await tester.tap(add);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Дутуу 2 орцыг сагсанд нэмлээ.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Дутуу 2 орцыг сагсанд нэмлээ.'), findsNothing);
    expect(find.text('Эдгээр орц аль хэдийн сагсанд байна'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    router.selectTab(MogoTabIndex.grocery);
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.text('Болсон улаан лооль'),
      find.byType(GroceryScreen),
    );
    expect(find.text('Болсон улаан лооль'), findsOneWidget);
    expect(find.text('Ургамлын тос'), findsWidgets);
  });

  testWidgets('pantry add updates home, pantry, and profile counts', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('8 орц бэлэн · 2 жор хийх боломжтой'), findsOneWidget);

    await tester.tap(find.text('Миний гал тогоо'));
    await tester.pumpAndSettle();
    expect(find.text('бэлэн орц'), findsOneWidget);
    expect(find.text('8'), findsWidgets);

    await scrollTo(
      tester,
      find.text('Орц шинээр нэмэх'),
      find.byType(PantryScreen),
    );
    await tester.tap(find.text('Орц шинээр нэмэх'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Лууван'));
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.text('Гал тогоонд нэмэх'),
      find.byType(AddIngredientScreen),
    );
    await tester.tap(find.text('Гал тогоонд нэмэх'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Лууван · 500 г · Хөргөгч нэмэгдлээ.'), findsOneWidget);
    await tester.pumpAndSettle();

    final store = MogoStoreScope.of(tester.element(find.byType(MogoShell)));
    expect(store.pantry, hasLength(9));
    expect(store.pantry.last.label, 'Лууван');
    final pantryLists = find.descendant(
      of: find.byType(PantryScreen),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    for (final widget in tester.widgetList<Scrollable>(pantryLists)) {
      tester.state<ScrollableState>(find.byWidget(widget)).position.jumpTo(0);
    }
    await tester.pump();
    expect(find.text('9'), findsWidgets);
    expect(find.text('9 орц бэлэн · 2 жор хийх боломжтой'), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await scrollTo(
      tester,
      find.text('9 бэлэн орц бүртгэлтэй'),
      find.byType(ProfileScreen),
    );
    expect(find.text('9 бэлэн орц бүртгэлтэй'), findsOneWidget);
    expect(
      MogoStoreScope.of(tester.element(find.byType(MogoShell))).pantry,
      hasLength(9),
    );
  });

  testWidgets('grocery checks survive a tab switch', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.grocery.navKey));
    await tester.pumpAndSettle();

    final garlic = find.widgetWithText(CheckboxListTile, 'Сармис');
    expect(tester.widget<CheckboxListTile>(garlic).value, isFalse);
    await tester.tap(garlic);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(garlic).value, isTrue);

    await tester.tap(find.byKey(MogoTab.home.navKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MogoTab.grocery.navKey));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Сармис'),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('saving preferences writes the store', (tester) async {
    await pumpApp(tester);
    final store = MogoStoreScope.of(tester.element(find.byType(MogoShell)));
    expect(store.preferences.people, 2);

    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Профайл засах'));
    await tester.pumpAndSettle();

    final people = find.text('2 хүн');
    await scrollTo(tester, people, find.byType(PreferencesScreen));
    final row = find.ancestor(of: people, matching: find.byType(Row)).first;
    await tester.tap(
      find.descendant(of: row, matching: find.byIcon(Icons.add_rounded)),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 хүн'), findsOneWidget);

    await scrollTo(
      tester,
      find.text('Сонголтыг хадгалах'),
      find.byType(PreferencesScreen),
    );
    await tester.tap(find.text('Сонголтыг хадгалах'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(store.preferences.people, 3);
    expect(find.text('Хоолны сонголт хадгалагдлаа.'), findsOneWidget);
  });

  testWidgets('favorite hit targets are at least 48 dp', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = MogoMemoryRepository.seeded();
    await repository.saveFavorites(<String>{'pasta'});
    final store = await MogoStore.open(
      repository: repository,
      recipes: MogoDemo.recipes,
    );
    addTearDown(store.dispose);

    await tester.pumpWidget(
      MogoStoreScope(
        store: store,
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                RecipeTile(recipe: store.recipeById('khuushuur')),
                RecipeFavoriteButton(
                  recipeId: 'pasta',
                  iconSize: 24,
                  padding: 8,
                  background: const Color(0xFFFFFFFF),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    void expectTarget(String label) {
      final size = tester.getSize(find.bySemanticsLabel(label));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }

    expectTarget(MogoCopy.addFavorite);
    expectTarget(MogoCopy.removeFavorite);
  });

  testWidgets('a failed store load can be retried', (tester) async {
    await tester.pumpWidget(MogoApp(repository: _BrokenRepository()));
    await tester.pumpAndSettle();

    expect(find.text(MogoCopy.loadingFailed), findsOneWidget);
    expect(find.text(MogoCopy.retry), findsOneWidget);
    expect(find.text(MogoCopy.homeGreeting), findsNothing);
  });
}

class _BrokenRepository extends MogoMemoryRepository {
  @override
  Future<Set<String>> loadFavorites() async {
    throw StateError('disk');
  }
}
