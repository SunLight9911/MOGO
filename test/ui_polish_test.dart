import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/links/mogo_links.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_prefs_repository.dart';
import 'package:mogo/core/theme/theme/mogo_theme.dart';
import 'package:mogo/features/catalog/mogo_recipe_catalog.dart';
import 'package:mogo/features/discover/presentation/discover_screen.dart';
import 'package:mogo/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';
import 'package:mogo/features/recipe/recipe_attribution.dart';
import 'package:mogo/features/search/presentation/search_screen.dart';
import 'package:mogo/shared/widgets/feedback/mogo_empty_state.dart';
import 'package:mogo/shared/widgets/feedback/mogo_error_state.dart';
import 'package:mogo/shared/widgets/feedback/mogo_loading_skeleton.dart';
import 'package:mogo/shared/widgets/media/mogo_photo.dart';
import 'package:mogo/shared/widgets/media/mogo_recipe_art.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final recipes = MogoRecipeCatalog.parse(
    File('content/recipes/recipes.json').readAsStringSync(),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MogoLinks.open = MogoLinks.launch;
  });

  tearDown(() {
    MogoLinks.open = MogoLinks.launch;
  });

  Future<void> phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
    return tester.binding.setSurfaceSize(size).then((_) {
      addTearDown(() => tester.binding.setSurfaceSize(null));
    });
  }

  test('fallback art is deterministic and follows cuisine and meal', () {
    final first = MogoRecipeArt.look(
      recipeId: 'bansh',
      cuisine: 'Монгол амт',
      meal: 'Оройн хоол',
    );
    final again = MogoRecipeArt.look(
      recipeId: 'bansh',
      cuisine: 'Монгол амт',
      meal: 'Оройн хоол',
    );
    final dessert = MogoRecipeArt.look(
      recipeId: 'boortsog',
      cuisine: 'Монгол амт',
      meal: 'Амттан',
    );
    expect(first.colors, again.colors);
    expect(first.icon, again.icon);
    expect(first.icon, isNot(dessert.icon));
    expect(
      MogoRecipeArt.isAssetPath('assets/images/recipes/bansh.webp'),
      isTrue,
    );
    expect(MogoRecipeArt.isNetworkPath('https://example.com/a.jpg'), isTrue);
  });

  testWidgets('startup shows a skeleton, then home', (tester) async {
    await phone(tester);
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    expect(find.byType(MogoLoadingSkeleton), findsWidgets);
    expect(find.text(MogoCopy.appName), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(find.byType(MogoLoadingSkeleton), findsNothing);
  });

  testWidgets('catalog load failure shows a Mongolian retry screen', (
    tester,
  ) async {
    await phone(tester);
    var attempts = 0;
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        catalogLoader: () async {
          attempts++;
          if (attempts == 1) {
            throw StateError('catalog');
          }
          return recipes;
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MogoErrorState), findsOneWidget);
    expect(find.text(MogoCopy.loadingFailed), findsOneWidget);
    expect(find.text(MogoCopy.loadingFailedDetail), findsOneWidget);
    expect(find.text(MogoCopy.retry), findsOneWidget);

    await tester.tap(find.text(MogoCopy.retry));
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('empty favorites and empty search use polished states', (
    tester,
  ) async {
    await phone(tester);
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    expect(find.byType(MogoEmptyState), findsOneWidget);
    expect(find.text(MogoCopy.favoritesEmptyTitle), findsOneWidget);
    expect(find.text(MogoCopy.favoritesEmptyMessage), findsOneWidget);

    await tester.tap(find.text(MogoCopy.favoritesEmptyAction));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byType(SearchScreen),
        matching: find.byType(TextField),
      ),
      'байхгүйжорxyz',
    );
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.searchEmptyTitle), findsOneWidget);
    expect(find.text(MogoCopy.searchEmptyMessage), findsOneWidget);
    expect(find.textContaining('MOGO AI'), findsNothing);
  });

  testWidgets('null image paints cuisine art and an asset path loads', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MogoTheme.light,
        home: const Column(
          children: [
            SizedBox(
              height: 80,
              width: 80,
              child: MogoPhoto(
                url: null,
                recipeId: 'bansh',
                cuisine: 'Монгол амт',
                meal: 'Оройн хоол',
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
    expect(find.byType(Icon), findsOneWidget);

    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
    );
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _BytesBundle(png),
        child: MaterialApp(
          theme: MogoTheme.light,
          home: const SizedBox(
            height: 80,
            width: 80,
            child: MogoPhoto(
              url: 'assets/images/recipes/bansh.webp',
              recipeId: 'bansh',
              cuisine: 'Монгол амт',
              meal: 'Оройн хоол',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: MogoTheme.light,
        home: const SizedBox(
          height: 80,
          width: 80,
          child: MogoPhoto(
            url: 'assets/images/recipes/missing.webp',
            recipeId: 'bansh',
            cuisine: 'Монгол амт',
            meal: 'Оройн хоол',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Icon), findsOneWidget);
  });

  testWidgets('onboarding is shown once and stays finished', (tester) async {
    await phone(tester);
    await tester.pumpWidget(const MogoApp());
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Алгасах'), findsOneWidget);

    await tester.tap(find.text('Алгасах'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(MogoPrefsRepository.onboardingSeenKey), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MogoApp());
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
  });

  testWidgets('attribution source and license links are tappable', (
    tester,
  ) async {
    await phone(tester);
    final opened = <Uri>[];
    MogoLinks.open = (uri) async {
      opened.add(uri);
      return true;
    };

    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'spaghetticarbonara');
    await tester.pumpAndSettle();

    final detail = find.byType(RecipeDetailScreen);
    await tester.scrollUntilVisible(
      find.text(MogoCopy.sourceLink),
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
    await tester.tap(find.text(MogoCopy.sourceLink));
    await tester.pumpAndSettle();
    expect(opened, isNotEmpty);
    expect(opened.last.scheme, 'https');

    await tester.tap(find.textContaining(MogoCopy.licenseLink));
    await tester.pumpAndSettle();
    expect(opened.last.toString(), contains('creativecommons.org'));

    MogoLinks.open = (uri) async => false;
    await tester.tap(find.text(MogoCopy.sourceLink));
    await tester.pump();
    expect(find.text(MogoCopy.linkFailed), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    final sources = find.text(mogoSourcesTitle);
    await tester.scrollUntilVisible(
      sources,
      300,
      scrollable: find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(sources);
    await tester.pumpAndSettle();
    await tester.tap(sources);
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.sourcesIntro), findsOneWidget);
    expect(find.text(MogoCopy.sourceLink), findsWidgets);

    MogoLinks.open = (uri) async {
      opened.add(uri);
      return true;
    };
    await tester.tap(find.text(MogoCopy.sourceLink).first);
    await tester.pumpAndSettle();
    expect(opened.last.scheme, 'https');
  });

  testWidgets('compact 320x568 layout does not overflow', (tester) async {
    await phone(tester, const Size(320, 568));
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final tab in MogoTab.values) {
      await tester.tap(find.byKey(tab.navKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    router.open(MogoPlace.cooking, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    router.pop();
    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.search, showNav: true);
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    router.pop();
    await tester.pumpAndSettle();
    router.open(MogoPlace.pantry, showNav: true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode builds the shell and recipe detail', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await phone(tester);
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();

    final theme = Theme.of(tester.element(find.text(MogoCopy.homeGreeting)));
    expect(theme.brightness, Brightness.dark);
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoverScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _BytesBundle extends CachingAssetBundle {
  _BytesBundle(this.bytes);

  final List<int> bytes;

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('assets/images/recipes/')) {
      return ByteData.sublistView(Uint8List.fromList(bytes));
    }
    return rootBundle.load(key);
  }
}
