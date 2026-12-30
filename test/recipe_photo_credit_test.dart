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
import 'package:mogo/core/theme/colors/mogo_palette.dart';
import 'package:mogo/core/theme/theme/mogo_theme.dart';
import 'package:mogo/features/catalog/mogo_recipe.dart';
import 'package:mogo/features/catalog/mogo_recipe_catalog.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';
import 'package:mogo/features/profile/presentation/recipe_sources_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';
import 'package:mogo/features/recipe/recipe_attribution.dart';
import 'package:mogo/shared/widgets/media/mogo_photo.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

const _fullCredit = <String, Object?>{
  'author': 'LittleT889',
  'license': 'CC BY 4.0',
  'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
  'sourceUrl': 'https://commons.wikimedia.org/wiki/File:Bansh.jpg',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final catalogJson = jsonDecode(
    File('content/recipes/recipes.json').readAsStringSync(),
  ) as List<dynamic>;

  List<Map<String, dynamic>> clonedCatalog() {
    return <Map<String, dynamic>>[
      for (final item in catalogJson) Map<String, dynamic>.from(item as Map),
    ];
  }

  void stripPhoto(Map<String, dynamic> recipe) {
    recipe['image'] = null;
    recipe.remove('imageCredit');
  }

  Map<String, dynamic> banshJson() {
    final recipe = Map<String, dynamic>.from(
      catalogJson.firstWhere((item) => (item as Map)['id'] == 'bansh') as Map,
    );
    stripPhoto(recipe);
    return recipe;
  }

  List<MogoRecipe> parseBansh(void Function(Map<String, dynamic> recipe) edit) {
    final recipe = banshJson();
    edit(recipe);
    return MogoRecipeCatalog.parse(jsonEncode(<Object?>[recipe]));
  }

  /// Fixture catalog with every shipped photo and credit removed, then
  /// optional bansh photo/credit applied. Independent of content PRs.
  List<MogoRecipe> fixtureCatalog({
    bool banshImage = false,
    bool banshCredit = false,
  }) {
    final recipes = clonedCatalog();
    for (final recipe in recipes) {
      stripPhoto(recipe);
    }
    final bansh = recipes.firstWhere((recipe) => recipe['id'] == 'bansh');
    if (banshImage) {
      bansh['image'] = 'assets/images/recipes/bansh.webp';
    }
    if (banshCredit) {
      bansh['imageCredit'] = Map<String, Object?>.from(_fullCredit);
    }
    return MogoRecipeCatalog.parse(jsonEncode(recipes));
  }

  setUp(() {
    MogoLinks.open = MogoLinks.launch;
  });

  tearDown(() {
    MogoLinks.open = MogoLinks.launch;
  });

  test('shipped catalog parses and photographed recipes have credits', () {
    final recipes = MogoRecipeCatalog.parse(jsonEncode(catalogJson));
    expect(recipes, isNotEmpty);
    for (final recipe in recipes) {
      if (!recipe.hasPhoto) {
        continue;
      }
      expect(recipe.imageCredit, isNotNull, reason: recipe.id);
      expect(recipe.imageCredit!.isDisplayable, isTrue, reason: recipe.id);
    }
  });

  test('parses a full imageCredit object', () {
    final recipe = parseBansh((json) {
      json['image'] = 'assets/images/recipes/bansh.webp';
      json['imageCredit'] = _fullCredit;
    }).single;
    final credit = recipe.imageCredit!;
    expect(credit.author, 'LittleT889');
    expect(credit.license, 'CC BY 4.0');
    expect(credit.licenseLabel, 'CC BY 4.0');
    expect(credit.licenseUrl, 'https://creativecommons.org/licenses/by/4.0/');
    expect(
      credit.sourceUrl,
      'https://commons.wikimedia.org/wiki/File:Bansh.jpg',
    );
    expect(credit.isDisplayable, isTrue);
    expect(recipe.hasPhoto, isTrue);
  });

  test('parses a partial imageCredit and drops blank keys', () {
    final authorOnly = parseBansh((json) {
      json['imageCredit'] = <String, Object?>{'author': '  Ada  '};
    }).single.imageCredit!;
    expect(authorOnly.author, 'Ada');
    expect(authorOnly.license, isNull);
    expect(authorOnly.isDisplayable, isTrue);

    final licenseOnly = parseBansh((json) {
      json['imageCredit'] = <String, Object?>{'license': 'CC-BY-SA-4.0'};
    }).single.imageCredit!;
    expect(licenseOnly.author, isNull);
    expect(licenseOnly.licenseLabel, 'CC BY-SA 4.0');
    expect(licenseOnly.isDisplayable, isTrue);
  });

  test('absent, null, or incomplete imageCredit does not crash', () {
    expect(parseBansh((_) {}).single.imageCredit, isNull);
    expect(
      parseBansh((json) => json['imageCredit'] = null).single.imageCredit,
      isNull,
    );
    expect(
      parseBansh((json) => json['imageCredit'] = 'LittleT889')
          .single
          .imageCredit,
      isNull,
    );
    expect(
      parseBansh(
        (json) => json['imageCredit'] = <String, Object?>{
          'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        },
      ).single.imageCredit,
      isNull,
    );
    expect(
      parseBansh(
        (json) => json['imageCredit'] = <String, Object?>{
          'author': 12,
          'license': '   ',
        },
      ).single.imageCredit,
      isNull,
    );
  });

  test('keeps only valid http or https credit URLs', () {
    final dropped = parseBansh((json) {
      json['imageCredit'] = <String, Object?>{
        'author': 'LittleT889',
        'license': 'CC BY 4.0',
        'licenseUrl': 'ftp://creativecommons.org/licenses/by/4.0/',
        'sourceUrl': 'not a url',
      };
    }).single.imageCredit!;
    expect(dropped.licenseUrl, isNull);
    expect(dropped.sourceUrl, isNull);
    expect(dropped.isDisplayable, isTrue);

    final http = parseBansh((json) {
      json['imageCredit'] = <String, Object?>{
        'author': 'LittleT889',
        'sourceUrl': 'http://example.com/photo',
        'licenseUrl': 'https://example.com/license',
      };
    }).single.imageCredit!;
    expect(http.sourceUrl, 'http://example.com/photo');
    expect(http.licenseUrl, 'https://example.com/license');
  });

  test('decode cache uses laid-out size times device pixel ratio', () {
    expect(mogoPhotoDecodeCache(width: 80, height: 80, devicePixelRatio: 2), (
      width: 160,
      height: null,
    ));
    expect(mogoPhotoDecodeCache(width: 80, height: 120, devicePixelRatio: 3), (
      width: null,
      height: 360,
    ));
    expect(
      mogoPhotoDecodeCache(
        width: double.infinity,
        height: 40,
        devicePixelRatio: 2,
      ),
      (width: null, height: 80),
    );
  });

  test('cover decode is at least the displayed size times DPR', () {
    const boxWidth = 288.0;
    const boxHeight = 240.0;
    const dpr = 3.0;
    final cache = mogoPhotoDecodeCache(
      width: boxWidth,
      height: boxHeight,
      devicePixelRatio: dpr,
      imageWidth: 1200,
      imageHeight: 900,
    );
    final displayWidth = (boxWidth * dpr).ceil();
    final displayHeight = (boxHeight * dpr).ceil();
    expect(cache.width, isNotNull);
    expect(cache.height, isNull);
    expect(cache.width, greaterThanOrEqualTo(displayWidth));
    final decodedHeight = (cache.width! * 900 / 1200).round();
    expect(decodedHeight, greaterThanOrEqualTo(displayHeight));
    expect(cache.width, 960);
  });

  Future<void> phone(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Future<void> pumpCatalog(
    WidgetTester tester,
    List<MogoRecipe> recipes,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _BytesBundle(_png),
        child: MogoApp(
          skipOnboarding: true,
          repository: MogoMemoryRepository(recipeCatalog: recipes),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSources(WidgetTester tester) async {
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
  }

  Finder sourcesScrollable() {
    return find
        .descendant(
          of: find.byType(RecipeSourcesScreen),
          matching: find.byType(Scrollable),
        )
        .first;
  }

  testWidgets('detail caption shows for a photo with credit and opens links', (
    tester,
  ) async {
    await phone(tester);
    final opened = <Uri>[];
    MogoLinks.open = (uri) async {
      opened.add(uri);
      return true;
    };
    await pumpCatalog(
      tester,
      fixtureCatalog(banshImage: true, banshCredit: true),
    );
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.byKey(const Key('recipe-photo-credit')), findsOneWidget);
    expect(find.textContaining('Зураг:'), findsOneWidget);
    expect(find.text('LittleT889'), findsOneWidget);
    expect(find.text('CC BY 4.0'), findsOneWidget);
    expect(find.text(mogoPhotoModifiedNote), findsOneWidget);

    final authorSize = tester.getSize(
      find.byKey(const Key('recipe-photo-credit-author')),
    );
    final licenseSize = tester.getSize(
      find.byKey(const Key('recipe-photo-credit-license')),
    );
    expect(authorSize.height, greaterThanOrEqualTo(48));
    expect(licenseSize.height, greaterThanOrEqualTo(48));
    expect(authorSize.width, greaterThanOrEqualTo(48));
    expect(licenseSize.width, greaterThanOrEqualTo(48));

    await tester.tap(find.byKey(const Key('recipe-photo-credit-author')));
    await tester.pumpAndSettle();
    expect(
      opened.last.toString(),
      'https://commons.wikimedia.org/wiki/File:Bansh.jpg',
    );

    await tester.tap(find.byKey(const Key('recipe-photo-credit-license')));
    await tester.pumpAndSettle();
    expect(
      opened.last.toString(),
      'https://creativecommons.org/licenses/by/4.0/',
    );

    MogoLinks.open = (uri) async => false;
    await tester.tap(find.byKey(const Key('recipe-photo-credit-author')));
    await tester.pump();
    expect(find.text(MogoCopy.linkFailed), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail caption stays hidden without a photo or a credit', (
    tester,
  ) async {
    await phone(tester);
    await pumpCatalog(tester, fixtureCatalog());
    var router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recipe-photo-credit')), findsNothing);
    expect(find.textContaining('Зураг:'), findsNothing);
    expect(find.text(mogoPhotoModifiedNote), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    await pumpCatalog(tester, fixtureCatalog(banshImage: true));
    router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsWidgets);
    expect(find.byKey(const Key('recipe-photo-credit')), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    await pumpCatalog(tester, fixtureCatalog(banshCredit: true));
    router = MogoScope.of(tester.element(find.byType(MogoShell)));
    router.open(MogoPlace.recipe, recipeId: 'bansh');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(RecipeDetailScreen),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('recipe-photo-credit')), findsNothing);
    expect(find.text(mogoPhotoModifiedNote), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sources screen lists photo credits and a calm empty state', (
    tester,
  ) async {
    await phone(tester);
    await pumpCatalog(tester, fixtureCatalog());
    await openSources(tester);
    expect(find.byType(RecipeSourcesScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('recipe-photo-sources-section')),
      300,
      scrollable: sourcesScrollable(),
    );
    expect(
      find.byKey(const Key('recipe-photo-sources-section')),
      findsOneWidget,
    );
    expect(find.text(mogoPhotoSourcesTitle), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(mogoPhotoSourcesEmptyTitle),
      300,
      scrollable: sourcesScrollable(),
    );
    expect(find.text(mogoPhotoSourcesEmptyTitle), findsOneWidget);
    expect(find.text(mogoPhotoSourcesEmptyMessage), findsOneWidget);
    expect(find.text(mogoPhotoModifiedNote), findsNothing);

    await tester.tap(find.byTooltip('Буцах'));
    await tester.pumpAndSettle();

    final opened = <Uri>[];
    MogoLinks.open = (uri) async {
      opened.add(uri);
      return true;
    };
    await pumpCatalog(
      tester,
      fixtureCatalog(banshImage: true, banshCredit: true),
    );
    await openSources(tester);
    final photoSection = find.byKey(const Key('recipe-photo-sources-section'));
    await tester.scrollUntilVisible(
      photoSection,
      300,
      scrollable: sourcesScrollable(),
    );
    expect(find.text(mogoPhotoSourcesEmptyTitle), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Зохиогч: LittleT889'),
      300,
      scrollable: sourcesScrollable(),
    );
    expect(find.text('Банш'), findsWidgets);
    expect(find.text('Зохиогч: LittleT889'), findsOneWidget);
    expect(find.text('Лиценз: CC BY 4.0'), findsOneWidget);
    expect(find.text(mogoPhotoModifiedNote), findsOneWidget);

    await tester.tap(find.text('Зохиогч: LittleT889'));
    await tester.pumpAndSettle();
    expect(
      opened.last.toString(),
      'https://commons.wikimedia.org/wiki/File:Bansh.jpg',
    );
    await tester.tap(find.text('Лиценз: CC BY 4.0'));
    await tester.pumpAndSettle();
    expect(
      opened.last.toString(),
      'https://creativecommons.org/licenses/by/4.0/',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'photo credit stays readable in light mode at 1.3 scale on 320px',
    (tester) async {
      await phone(
        tester,
        size: const Size(320, 568),
        brightness: Brightness.light,
        textScale: 1.3,
      );
      await pumpCatalog(
        tester,
        fixtureCatalog(banshImage: true, banshCredit: true),
      );
      final router = MogoScope.of(tester.element(find.byType(MogoShell)));
      router.open(MogoPlace.recipe, recipeId: 'bansh');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('recipe-photo-credit')), findsOneWidget);
      expect(find.text(mogoPhotoModifiedNote), findsOneWidget);
      expect(tester.takeException(), isNull);

      router.pop();
      await tester.pumpAndSettle();
      await openSources(tester);
      await tester.scrollUntilVisible(
        find.text(mogoPhotoModifiedNote),
        300,
        scrollable: sourcesScrollable(),
      );
      expect(find.text(mogoPhotoModifiedNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'photo credit stays readable in dark mode at 1.3 scale on 320px',
    (tester) async {
      await phone(
        tester,
        size: const Size(320, 568),
        brightness: Brightness.dark,
        textScale: 1.3,
      );
      await pumpCatalog(
        tester,
        fixtureCatalog(banshImage: true, banshCredit: true),
      );
      final router = MogoScope.of(tester.element(find.byType(MogoShell)));
      router.open(MogoPlace.recipe, recipeId: 'bansh');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('recipe-photo-credit')), findsOneWidget);
      expect(find.text(mogoPhotoModifiedNote), findsOneWidget);
      expect(tester.takeException(), isNull);

      final prefix = tester.widget<Text>(find.text(mogoPhotoCreditPrefix));
      expect(prefix.style?.color, MogoPalette.dark.textSecondary);
      final author = tester.widget<Text>(find.text('LittleT889'));
      expect(author.style?.color, MogoPalette.dark.coral);
      final modified = tester.widget<Text>(find.text(mogoPhotoModifiedNote));
      expect(modified.style?.color, MogoPalette.dark.textSecondary);

      router.pop();
      await tester.pumpAndSettle();
      await openSources(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('recipe-photo-sources-section')),
        300,
        scrollable: sourcesScrollable(),
      );
      expect(find.text(mogoPhotoSourcesTitle), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Зохиогч: LittleT889'),
        300,
        scrollable: sourcesScrollable(),
      );
      expect(find.text('Зохиогч: LittleT889'), findsOneWidget);
      expect(find.text(mogoPhotoModifiedNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mogo_photo requests a resized decode for asset images', (
    tester,
  ) async {
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _BytesBundle(_png),
        child: MaterialApp(
          theme: MogoTheme.light,
          home: const Center(
            child: SizedBox(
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
      ),
    );
    await tester.pumpAndSettle();

    final image = tester.widget<Image>(find.byType(Image));
    final dpr = tester.view.devicePixelRatio;
    final expected = (80 * dpr).ceil();
    expect(image.image, isA<ResizeImage>());
    final resized = image.image as ResizeImage;
    expect(resized.width, expected);
    expect(resized.width, greaterThanOrEqualTo(expected));
    expect(resized.width, lessThan(1200));
    expect(resized.height, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail-sized photo decode covers the box at device DPR', (
    tester,
  ) async {
    const boxWidth = 288.0;
    const boxHeight = 240.0;
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _BytesBundle(_png),
        child: MaterialApp(
          theme: MogoTheme.light,
          home: const Center(
            child: SizedBox(
              height: boxHeight,
              width: boxWidth,
              child: MogoPhoto(
                url: 'assets/images/recipes/bansh.webp',
                recipeId: 'bansh',
                cuisine: 'Монгол амт',
                meal: 'Оройн хоол',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<ResizeImage>());
    final resized = image.image as ResizeImage;
    final dpr = tester.view.devicePixelRatio;
    final displayWidth = (boxWidth * dpr).ceil();
    final displayHeight = (boxHeight * dpr).ceil();
    expect(resized.width, isNotNull);
    expect(resized.width, greaterThanOrEqualTo(displayWidth));
    // The fixture PNG is square, so a cover decode uses the longer box side.
    expect(resized.width, greaterThanOrEqualTo(displayHeight));
    expect(tester.takeException(), isNull);
  });
}

class _BytesBundle extends CachingAssetBundle {
  _BytesBundle(this.bytes);

  final Uint8List bytes;

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('assets/images/recipes/')) {
      return ByteData.sublistView(bytes);
    }
    return rootBundle.load(key);
  }
}
