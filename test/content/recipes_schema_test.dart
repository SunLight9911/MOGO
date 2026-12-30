import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';

// Content rules for content/recipes/recipes.json.
//
// main's MogoDemo has no tagVocabulary and no quickMinutes yet. Those live on
// fix/recipe-data (PR #4, 27c272d), so the vocabulary and the 20 minute
// «хурдан» limit are copied here. Demo recipe ids come from the catalog this
// test actually compiles against.
//
// «хурдан» on a recipe whose timers add up to more than [quickSeconds] is an
// error. A recipe that is short enough but omits the tag is only a warning in
// the generator checks, and does not fail this test.
//
// The JSON is read from the package root. `flutter test` uses that directory
// as the working directory, including in CI, so the file does not need to be
// a Flutter asset.

const tagVocabulary = <String>[
  'эрүүл',
  'цагаан хоол',
  'хурдан',
  'өглөө',
  'орой',
  'амттан',
  'монгол',
  'итали',
  'ази',
  'махтай',
];

const quickSeconds = 20 * 60;

const expectedRecipeCount = 50;
const expectedMongolCount = 20;
const mongolCuisine = 'Монгол амт';

// Approved content cuisines, plus every cuisine string already used by
// MogoDemo.recipes on this branch (the same set as fix/recipe-data).
// «Итали зоог» and «Монгол амт» appear in both groups.
const allowedCuisines = <String>{
  'Монгол амт',
  'Итали зоог',
  'Ази хоол',
  'Европ хоол',
  'Америк хоол',
  'Газар дундын хоол',
  'Уламжлалт',
  'Хурдан хоол',
  'Өглөөний цай',
  'Эрүүл хоол',
  'Амттан',
  'Оройн хоол',
};

const meals = <String>{'Өглөөний цай', 'Өдрийн хоол', 'Оройн хоол', 'Амттан'};

const levels = <String>{'Хялбар', 'Дунд', 'Дунд зэрэг', 'Хурдан'};

const units = <String>{'г', 'мл', 'ш', 'хумс', 'чимх', 'халбага', 'зүсэм'};

const countUnits = <String>{'ш', 'хумс', 'зүсэм'};

const minPerServingCount = 0.25;

const cuisineTag = <String, String>{
  'Монгол амт': 'монгол',
  'Итали зоог': 'итали',
  'Ази хоол': 'ази',
};

const mealTag = <String, String>{
  'Өглөөний цай': 'өглөө',
  'Оройн хоол': 'орой',
  'Амттан': 'амттан',
};

const requiredKeys = <String>{
  'id',
  'title',
  'blurb',
  'cuisine',
  'meal',
  'level',
  'kcal',
  'baseServings',
  'portions',
  'tags',
  'ingredients',
  'steps',
  'source',
};

const forbiddenKeys = <String>{'minutes', 'rating', 'favorite'};

const optionalKeys = <String>{'image', 'imageCredit'};

const imageCreditKeys = <String>{
  'author',
  'license',
  'licenseUrl',
  'sourceUrl',
};

const recipeImageMaxBytes = 200 * 1024;

String recipeImagePath(String id) => 'assets/images/recipes/$id.webp';

const ingredientKeys = <String>{'name', 'label', 'note', 'amount', 'unit'};

const stepKeys = <String>{'title', 'body', 'timeLabel', 'timerSeconds'};

const stepOptionalKeys = <String>{'tip'};

// api/openapi.yaml components.parameters.RecipeId and
// components.schemas.Recipe.properties.id both use "^[a-z][a-z0-9]*$".
final idPattern = RegExp(r'^[a-z][a-z0-9]*$');
final ingredientNamePattern = RegExp(r'^[а-яёөү]+(?: [а-яёөү]+)*$');
final latinPattern = RegExp(r'[A-Za-z]');
final oldPepperPattern = RegExp('перец|перц');
final sourcePattern = RegExp(r'^https?://\S+$');

// License identifiers stored on source.license. CC-BY-SA-4.0 is the
// Wikibooks text license (https://en.wikibooks.org/wiki/Wikibooks:Copyrights).
// MOGO-original means the recipe has no third-party source.
const allowedLicenses = <String>{
  'CC-BY-4.0',
  'CC-BY-SA-3.0',
  'CC-BY-SA-4.0',
  'CC0-1.0',
  'public-domain',
  'MOGO-original',
};

const sourceKeys = <String>{
  'title',
  'url',
  'author',
  'license',
  'licenseUrl',
  'modified',
};

// Deed URL for each CC identifier. A CC recipe's licenseUrl must be exactly
// the URL for its license.
const licenseUrls = <String, String>{
  'CC-BY-4.0': 'https://creativecommons.org/licenses/by/4.0/',
  'CC-BY-SA-3.0': 'https://creativecommons.org/licenses/by-sa/3.0/',
  'CC-BY-SA-4.0': 'https://creativecommons.org/licenses/by-sa/4.0/',
  'CC0-1.0': 'https://creativecommons.org/publicdomain/zero/1.0/',
};
final rangePattern = RegExp(r'\d+\s*[–—-]\s*\d+');
final durationPattern = RegExp(r'(\d+(?:[.,]\d+)?)\s*(цаг|минут|мин|секунд)');

const recipeFilePath = 'content/recipes/recipes.json';

void main() {
  final demoIds = MogoDemo.recipes.map((recipe) => recipe.id).toSet();

  test('batch 1 recipes satisfy the content schema', () {
    expect(demoIds, isNotEmpty);
    final file = File(recipeFilePath);
    expect(
      file.existsSync(),
      isTrue,
      reason:
          'Missing $recipeFilePath. Run flutter test from the package root '
          '(cwd: ${Directory.current.path}).',
    );

    final decoded = jsonDecode(file.readAsStringSync());
    expect(
      decoded,
      isA<List<dynamic>>(),
      reason: 'top level must be a JSON array',
    );
    final errors = validateRecipes(decoded as List<dynamic>, demoIds);
    expect(errors, isEmpty, reason: errors.join('\n'));

    final referenced = <String>{};
    for (final item in decoded) {
      final recipe = item as Map<String, dynamic>;
      final image = recipe['image'];
      if (image is String) referenced.add(image);
    }
    final imageDir = Directory('assets/images/recipes');
    expect(imageDir.existsSync(), isTrue, reason: imageDir.path);
    final webps =
        imageDir
            .listSync()
            .whereType<File>()
            .where((file) => file.path.endsWith('.webp'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    expect(webps, isNotEmpty);
    for (final file in webps) {
      final relative = 'assets/images/recipes/${file.uri.pathSegments.last}';
      expect(
        referenced,
        contains(relative),
        reason: 'orphan recipe photo $relative',
      );
      expect(
        file.lengthSync(),
        lessThanOrEqualTo(recipeImageMaxBytes),
        reason: relative,
      );
    }
  });

  test('duration phrases sum to whole seconds', () {
    expect(bodySeconds('хучиж 20 минут амраана.').seconds, 20 * 60);
    expect(bodySeconds('бага галд 1 цаг 30 минут чанана.').seconds, 90 * 60);
    expect(bodySeconds('Хөргөгчинд 4 цаг тогтооно.').seconds, 4 * 3600);
    expect(bodySeconds('2 мин байлгана.').seconds, 120);
    expect(bodySeconds('2 мин.').seconds, 120);
    expect(bodySeconds('Таваглаад өгнө.').seconds, isNull);
    expect(bodySeconds('Таваглаад өгнө.').found, isFalse);
  });

  test('each step timeLabel matches timerSeconds', () {
    // timerSeconds is the source of truth. Approved labels are «N мин»,
    // «N цаг», and «N цаг M мин». A step with no countdown is «Бэлэн».
    // fix/recipe-data's demo steps use «N мин» from 1 minute upward and
    // «Бэлэн» when timerSeconds is null. None are under one minute, and
    // none use a seconds label, so this batch does not add one.
    expect(timeLabelFor(null), 'Бэлэн');
    expect(timeLabelFor(60), '1 мин');
    expect(timeLabelFor(20 * 60), '20 мин');
    expect(timeLabelFor(25 * 60), '25 мин');
    expect(timeLabelFor(30 * 60), '30 мин');
    expect(timeLabelFor(40 * 60), '40 мин');
    expect(timeLabelFor(60 * 60), '1 цаг');
    expect(timeLabelFor(90 * 60), '1 цаг 30 мин');
    expect(timeLabelFor(4 * 60 * 60), '4 цаг');

    final decoded =
        jsonDecode(File(recipeFilePath).readAsStringSync()) as List<dynamic>;
    for (final recipe in decoded) {
      final steps = (recipe as Map<String, dynamic>)['steps'] as List<dynamic>;
      for (final step in steps) {
        final fields = step as Map<String, dynamic>;
        expect(
          fields['timeLabel'],
          timeLabelFor(fields['timerSeconds'] as int?),
          reason: '${recipe['id']} ${fields['title']}',
        );
      }
    }
  });

  test('every photo has a complete imageCredit that matches NOTICE.md', () {
    final notice = File('content/NOTICE.md').readAsStringSync();
    final credits = noticePhotoCredits(notice);
    final decoded =
        jsonDecode(File(recipeFilePath).readAsStringSync()) as List<dynamic>;
    final photographed = <String>{};
    for (final item in decoded) {
      final recipe = item as Map<String, dynamic>;
      final id = recipe['id'] as String;
      final image = recipe['image'];
      if (image == null) {
        expect(
          recipe['imageCredit'],
          isNull,
          reason: '$id has no photo, so imageCredit must be absent or null',
        );
        expect(
          credits.containsKey(id),
          isFalse,
          reason: '$id has no photo, so NOTICE.md must not credit one',
        );
        continue;
      }
      photographed.add(id);
      final credit = recipe['imageCredit'];
      expect(credit, isA<Map>(), reason: '$id imageCredit');
      final fields = credit as Map;
      for (final key in imageCreditKeys) {
        expect(fields[key], isA<String>(), reason: '$id $key');
        expect(
          (fields[key] as String).trim(),
          isNotEmpty,
          reason: '$id $key must be a non-empty string',
        );
      }
      expect(
        fields['licenseUrl'],
        startsWith('https://'),
        reason: '$id licenseUrl',
      );
      expect(
        fields['sourceUrl'],
        startsWith('https://'),
        reason: '$id sourceUrl',
      );
      final noticeCredit = credits[id];
      expect(noticeCredit, isNotNull, reason: '$id missing from NOTICE.md');
      expect(fields['author'], noticeCredit!['author'], reason: '$id author');
      expect(fields['license'], noticeCredit['license'], reason: '$id license');
      expect(
        fields['licenseUrl'],
        noticeCredit['licenseUrl'],
        reason: '$id licenseUrl',
      );
      expect(
        fields['sourceUrl'],
        noticeCredit['sourceUrl'],
        reason: '$id sourceUrl',
      );
    }
    expect(photographed, isNotEmpty);
    expect(credits.keys.toSet(), photographed);
  });

  test('NOTICE.md attributes every CC recipe', () {
    final notice = File('content/NOTICE.md').readAsStringSync();
    final decoded =
        jsonDecode(File(recipeFilePath).readAsStringSync()) as List<dynamic>;
    var covered = 0;
    for (final item in decoded) {
      final recipe = item as Map<String, dynamic>;
      final source = recipe['source'] as Map<String, dynamic>;
      final license = source['license'];
      if (license is! String || !license.startsWith('CC-')) continue;
      covered += 1;
      expect(notice, contains('## ${recipe['id']}'));
      expect(notice, contains(recipe['title'] as String));
      expect(notice, contains(source['title'] as String));
      expect(notice, contains(source['url'] as String));
      expect(notice, contains('Wikibooks contributors'));
      expect(notice, contains(source['licenseUrl'] as String));
      expect(notice, contains('MOGO translated and adapted'));
    }
    expect(covered, greaterThan(0));
  });

  test('allowed cuisines cover the demo catalog', () {
    final demoCuisines = MogoDemo.recipes
        .map((recipe) => recipe.cuisine)
        .toSet();
    expect(demoCuisines.difference(allowedCuisines), isEmpty);
  });

  test('ingredient names are lowercase Mongolian words', () {
    expect(ingredientNamePattern.hasMatch('байцаа'), isTrue);
    expect(ingredientNamePattern.hasMatch('үхрийн татсан мах'), isTrue);
    expect(ingredientNamePattern.hasMatch('өндөг'), isTrue);
    expect(ingredientNamePattern.hasMatch('ёотон'), isTrue);
    expect(ingredientNamePattern.hasMatch('Байцаа'), isFalse);
    expect(ingredientNamePattern.hasMatch('soy sauce'), isFalse);
    expect(ingredientNamePattern.hasMatch('байцаа '), isFalse);
  });

  test('schema rules reject broken recipes and allow a well formed one', () {
    expect(schemaErrors([validRecipe()], const {}), isEmpty);

    final collision = validRecipe()..['id'] = 'pasta';
    expect(
      schemaErrors([collision], {'pasta'}),
      contains('id collides with existing demo recipe: pasta'),
    );

    final hyphenated = validRecipe()..['id'] = 'guriltai-shul';
    expect(
      schemaErrors([hyphenated], const {}).join('\n'),
      contains(r'id must match ^[a-z][a-z0-9]*$'),
    );

    final duplicate = validRecipe();
    expect(
      schemaErrors([duplicate, validRecipe()], const {}),
      contains('duplicate id: sampledish'),
    );

    final latin = validRecipe()..['title'] = 'Pasta хоол';
    expect(
      schemaErrors([latin], const {}).join('\n'),
      contains('latin letters in title'),
    );

    final missingSource = validRecipe()..remove('source');
    expect(
      schemaErrors([missingSource], const {}),
      contains(contains('missing source')),
    );

    final blankSource = validRecipe()..['source'] = '  ';
    expect(
      schemaErrors([blankSource], const {}).join('\n'),
      contains('source has the wrong type'),
    );

    final missingLicense = validRecipe();
    (missingLicense['source'] as Map<String, Object?>).remove('license');
    expect(
      schemaErrors([missingLicense], const {}).join('\n'),
      contains('license'),
    );

    final outsideLicense = validRecipe();
    (outsideLicense['source'] as Map<String, Object?>)['license'] = 'MIT';
    expect(
      schemaErrors([outsideLicense], const {}).join('\n'),
      contains('license MIT is not allowed'),
    );

    final ccWithoutCredit = validRecipe();
    ccWithoutCredit['source'] = <String, Object?>{
      'title': 'Cookbook:Example',
      'url': null,
      'author': null,
      'license': 'CC-BY-SA-4.0',
      'licenseUrl': null,
      'modified': true,
    };
    final ccErrors = schemaErrors([ccWithoutCredit], const {}).join('\n');
    expect(ccErrors, contains('source url'));
    expect(ccErrors, contains('author'));
    expect(ccErrors, contains('licenseUrl'));

    final notModified = _ccRecipe()..['modified'] = false;
    expect(
      schemaErrors([_recipeWithSource(notModified)], const {}).join('\n'),
      contains('modified must be true'),
    );

    final otherHost = _ccRecipe()
      ..['url'] = 'https://soupfestivals.com/soups/example';
    expect(
      schemaErrors([_recipeWithSource(otherHost)], const {}).join('\n'),
      contains('en.wikibooks.org'),
    );

    final wrongDeed = _ccRecipe()
      ..['licenseUrl'] = 'https://example.com/not-a-license';
    expect(
      schemaErrors([_recipeWithSource(wrongDeed)], const {}).join('\n'),
      contains('licenseUrl must match'),
    );

    final bareTitle = _ccRecipe()..['title'] = 'Example dish';
    expect(
      schemaErrors([_recipeWithSource(bareTitle)], const {}).join('\n'),
      contains('Cookbook:'),
    );

    final storedMinutes = validRecipe()..['minutes'] = 5;
    expect(
      schemaErrors([storedMinutes], const {}),
      contains(contains('forbidden field minutes')),
    );

    final unknownTag = validRecipe()..['tags'] = ['монгол', 'орой', 'шинэ'];
    expect(
      schemaErrors([unknownTag], const {}).join('\n'),
      contains('not in tagVocabulary'),
    );

    final europe = validRecipe()
      ..['cuisine'] = 'Европ хоол'
      ..['tags'] = <String>['махтай', 'орой'];
    expect(schemaErrors([europe], const {}), isEmpty);

    final traditional = validRecipe()
      ..['cuisine'] = 'Уламжлалт'
      ..['tags'] = <String>['махтай', 'орой'];
    expect(schemaErrors([traditional], const {}), isEmpty);

    final unknownCuisine = validRecipe()
      ..['cuisine'] = 'Франц хоол'
      ..['tags'] = <String>['махтай', 'орой'];
    expect(
      schemaErrors([unknownCuisine], const {}).join('\n'),
      contains('cuisine Франц хоол is not allowed'),
    );

    final italyTagOnEurope = validRecipe()
      ..['cuisine'] = 'Европ хоол'
      ..['tags'] = <String>['итали', 'махтай', 'орой'];
    expect(
      schemaErrors([italyTagOnEurope], const {}).join('\n'),
      contains('cuisine Европ хоол and tag итали disagree'),
    );

    final zeroTimer = validRecipe();
    (zeroTimer['steps'] as List<dynamic>)[0] = <String, Object?>{
      'title': 'Холих',
      'body': 'Гурилаа хутгана.',
      'timeLabel': '0 мин',
      'timerSeconds': 0,
    };
    expect(
      schemaErrors([zeroTimer], const {}).join('\n'),
      contains('timerSeconds must be null or a positive int'),
    );

    final quickEnough = validRecipe();
    (quickEnough['steps'] as List<dynamic>)[0] = <String, Object?>{
      'title': 'Холих',
      'body': 'Гурилаа 20 минут зуурна.',
      'timeLabel': '20 мин',
      'timerSeconds': quickSeconds,
    };
    (quickEnough['tags'] as List<dynamic>).add('хурдан');
    expect(schemaErrors([quickEnough], const {}), isEmpty);

    final tooLongForQuick = validRecipe();
    (tooLongForQuick['steps'] as List<dynamic>)[0] = <String, Object?>{
      'title': 'Холих',
      'body': 'Гурилаа 21 минут зуурна.',
      'timeLabel': '21 мин',
      'timerSeconds': quickSeconds + 60,
    };
    (tooLongForQuick['tags'] as List<dynamic>).add('хурдан');
    expect(
      schemaErrors([tooLongForQuick], const {}).join('\n'),
      contains('tagged хурдан'),
    );

    final shortWithoutTag = validRecipe();
    expect(schemaErrors([shortWithoutTag], const {}), isEmpty);

    final mismatchedLabel = validRecipe();
    (mismatchedLabel['steps'] as List<dynamic>)[0] = <String, Object?>{
      'title': 'Холих',
      'body': 'Гурилаа 5 минут зуурна.',
      'timeLabel': '5 минут',
      'timerSeconds': 300,
    };
    expect(
      schemaErrors([mismatchedLabel], const {}).join('\n'),
      contains('timeLabel'),
    );

    final ranged = validRecipe();
    (ranged['steps'] as List<dynamic>)[0] = <String, Object?>{
      'title': 'Холих',
      'body': 'Гурилаа 5–7 минут зуурна.',
      'timeLabel': '5 мин',
      'timerSeconds': 300,
    };
    expect(
      schemaErrors([ranged], const {}).join('\n'),
      contains('number range in body'),
    );

    final tinyClove = validRecipe();
    (tinyClove['ingredients'] as List<dynamic>)[0] = <String, Object?>{
      'name': 'сармис',
      'label': 'Сармис',
      'note': 'жингийн',
      'amount': 1,
      'unit': 'хумс',
    };
    tinyClove['baseServings'] = 8;
    tinyClove['portions'] = 8;
    expect(
      schemaErrors([tinyClove], const {}).join('\n'),
      contains('per serving'),
    );

    final zeroPortions = validRecipe()..['portions'] = 0;
    expect(
      schemaErrors([zeroPortions], const {}).join('\n'),
      contains('portions must be a positive int'),
    );

    final mismatchedPortions = validRecipe()..['portions'] = 3;
    expect(
      schemaErrors([mismatchedPortions], const {}).join('\n'),
      contains('portions must equal baseServings'),
    );

    final missingPortions = validRecipe()..remove('portions');
    expect(
      schemaErrors([missingPortions], const {}),
      contains(contains('missing portions')),
    );

    final oldPepper = validRecipe()..['blurb'] = 'Давс, перцтэй шөл.';
    expect(
      schemaErrors([oldPepper], const {}).join('\n'),
      contains('old pepper spelling'),
    );

    final withRating = validRecipe()..['rating'] = 4.9;
    expect(
      schemaErrors([withRating], const {}),
      contains(contains('forbidden field rating')),
    );

    final mismatchedImage = validRecipe()
      ..['image'] = 'assets/images/recipes/other.webp';
    expect(
      schemaErrors([mismatchedImage], const {}),
      contains(
        contains('image must be null or assets/images/recipes/sampledish.webp'),
      ),
    );

    final missingImageFile = validRecipe()
      ..['image'] = 'assets/images/recipes/sampledish.webp';
    expect(
      schemaErrors([missingImageFile], const {}),
      contains(contains('image file is missing')),
    );

    final photoWithoutCredit = validRecipe()
      ..['image'] = 'assets/images/recipes/sampledish.webp';
    expect(
      schemaErrors([photoWithoutCredit], const {}).join('\n'),
      contains('imageCredit'),
    );

    final creditWithoutPhoto = validRecipe()
      ..['imageCredit'] = <String, Object?>{
        'author': 'Example',
        'license': 'CC BY 4.0',
        'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        'sourceUrl': 'https://commons.wikimedia.org/wiki/File:Example.jpg',
      };
    expect(
      schemaErrors([creditWithoutPhoto], const {}).join('\n'),
      contains('imageCredit requires a photo'),
    );
  });
}

List<String> schemaErrors(List<dynamic> data, Set<String> demoIds) {
  return validateRecipes(
    data,
    demoIds,
  ).where((error) => !error.startsWith('expected ')).toList();
}

Map<String, dynamic> validRecipe() {
  return <String, dynamic>{
    'id': 'sampledish',
    'image': null,
    'title': 'Жишээ хоол',
    'blurb': 'Богино тайлбар.',
    'cuisine': 'Монгол амт',
    'meal': 'Оройн хоол',
    'level': 'Хялбар',
    'kcal': 400,
    'baseServings': 2,
    'portions': 2,
    'tags': <String>['монгол', 'махтай', 'орой'],
    'ingredients': <Map<String, Object?>>[
      <String, Object?>{
        'name': 'гурил',
        'label': 'Гурил',
        'note': 'улаан буудайн',
        'amount': 200,
        'unit': 'г',
      },
    ],
    'steps': <Map<String, Object?>>[
      <String, Object?>{
        'title': 'Холих',
        'body': 'Гурилаа 5 минут зуурна.',
        'timeLabel': '5 мин',
        'timerSeconds': 300,
      },
      <String, Object?>{
        'title': 'Таваглах',
        'body': 'Халуун өгнө.',
        'timeLabel': 'Бэлэн',
        'timerSeconds': null,
      },
    ],
    'source': <String, Object?>{
      'title': 'MOGO',
      'url': null,
      'author': null,
      'license': 'MOGO-original',
      'licenseUrl': null,
      'modified': false,
    },
  };
}

Map<String, Object?> _ccRecipe() {
  return <String, Object?>{
    'title': 'Cookbook:Example',
    'url': 'https://en.wikibooks.org/wiki/Cookbook:Example',
    'author': 'Wikibooks contributors',
    'license': 'CC-BY-SA-4.0',
    'licenseUrl': 'https://creativecommons.org/licenses/by-sa/4.0/',
    'modified': true,
  };
}

Map<String, dynamic> _recipeWithSource(Map<String, Object?> source) {
  return validRecipe()..['source'] = source;
}

List<String> validateRecipes(List<dynamic> data, Set<String> demoIds) {
  final errors = <String>[];

  void err(String message) => errors.add(message);

  if (data.length != expectedRecipeCount) {
    err('expected $expectedRecipeCount recipes, found ${data.length}');
  }

  final idCounts = <Object?, int>{};
  for (final item in data) {
    if (item is! Map<String, dynamic>) continue;
    final id = item['id'];
    idCounts[id] = (idCounts[id] ?? 0) + 1;
  }
  for (final entry in idCounts.entries) {
    if (entry.value > 1) {
      err('duplicate id: ${entry.key}');
    }
    if (entry.key is String && demoIds.contains(entry.key)) {
      err('id collides with existing demo recipe: ${entry.key}');
    }
  }

  final ingredientSignatures = <String, int>{};
  final stepSignatures = <String, int>{};
  final stepBodies = <String, int>{};
  var mongol = 0;
  final vocabulary = tagVocabulary.toSet();

  for (var index = 0; index < data.length; index++) {
    final item = data[index];
    final idLabel = item is Map ? item['id'] ?? '?' : '?';
    final where = '[$index] $idLabel';
    if (item is! Map<String, dynamic>) {
      err('$where: recipe is not an object');
      continue;
    }
    final recipe = item;

    var typesOk = true;
    for (final key in requiredKeys) {
      if (!recipe.containsKey(key)) {
        err('$where: missing $key');
        typesOk = false;
      } else if (!_matchesRequiredType(key, recipe[key])) {
        err('$where: $key has the wrong type');
        typesOk = false;
      }
    }
    final forbidden = recipe.keys.where(forbiddenKeys.contains).toList()
      ..sort();
    for (final key in forbidden) {
      err('$where: forbidden field $key');
    }
    final extra =
        recipe.keys
            .where(
              (key) =>
                  !requiredKeys.contains(key) &&
                  !optionalKeys.contains(key) &&
                  !forbiddenKeys.contains(key),
            )
            .toList()
          ..sort();
    if (extra.isNotEmpty) {
      err('$where: unknown fields $extra');
    }
    if (!typesOk) continue;

    final idForImage = recipe['id'];
    if (idForImage is String) {
      if (!recipe.containsKey('image')) {
        err('$where: missing image');
      } else {
        final image = recipe['image'];
        final expected = recipeImagePath(idForImage);
        if (image != null && (image is! String || image != expected)) {
          err('$where: image must be null or $expected');
        } else if (image is String && !File(expected).existsSync()) {
          err('$where: image file is missing: $expected');
        }
        _checkImageCredit(recipe, image, where, err);
      }
    }

    final id = recipe['id'] as String;
    final title = recipe['title'] as String;
    final blurb = recipe['blurb'] as String;
    final cuisine = recipe['cuisine'] as String;
    final meal = recipe['meal'] as String;
    final level = recipe['level'] as String;
    final kcal = recipe['kcal'] as int;
    final baseServings = recipe['baseServings'] as int;
    final tags = recipe['tags'] as List<dynamic>;
    final ingredients = recipe['ingredients'] as List<dynamic>;
    final steps = recipe['steps'] as List<dynamic>;
    final source = recipe['source'];

    if (!idPattern.hasMatch(id)) {
      err('$where: id must match ^[a-z][a-z0-9]*\$');
    }
    for (final entry in <String, String>{
      'title': title,
      'blurb': blurb,
      'cuisine': cuisine,
      'meal': meal,
      'level': level,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        err('$where: empty ${entry.key}');
      }
      if (latinPattern.hasMatch(entry.value)) {
        err('$where: latin letters in ${entry.key}: ${entry.value}');
      }
      if (oldPepperPattern.hasMatch(entry.value)) {
        err('$where: ${entry.key} uses the old pepper spelling');
      }
    }
    if (!allowedCuisines.contains(cuisine)) {
      err('$where: cuisine $cuisine is not allowed');
    }
    if (!meals.contains(meal)) {
      err('$where: meal $meal is not a known meal');
    }
    if (!levels.contains(level)) {
      err('$where: level $level is not a known level');
    }
    if (kcal < 30 || kcal > 1500) {
      err('$where: kcal $kcal out of range 30..1500');
    }
    if (baseServings < 1) {
      err('$where: baseServings must be >= 1');
    }
    final portions = recipe['portions'] as int;
    if (portions < 1) {
      err('$where: portions must be a positive int');
    } else if (portions != baseServings) {
      err('$where: portions must equal baseServings');
    }
    _checkSource(source, where, err);
    if (cuisine == mongolCuisine) mongol++;

    if (tags.isEmpty) {
      err('$where: tags empty');
    }
    final tagStrings = <String>[];
    for (final tag in tags) {
      if (tag is! String || !vocabulary.contains(tag)) {
        err('$where: tag $tag not in tagVocabulary');
      } else {
        tagStrings.add(tag);
        if (tag != canonical(tag)) {
          err('$where: tag $tag not canonical');
        }
      }
    }
    if (tagStrings.length == tags.length &&
        tagStrings.toSet().length != tagStrings.length) {
      err('$where: duplicate tags');
    }
    for (final entry in cuisineTag.entries) {
      final matchesCuisine = cuisine == entry.key;
      final hasTag = tags.contains(entry.value);
      if (matchesCuisine != hasTag) {
        err('$where: cuisine $cuisine and tag ${entry.value} disagree');
      }
    }
    for (final entry in mealTag.entries) {
      final matchesMeal = meal == entry.key;
      final hasTag = tags.contains(entry.value);
      if (matchesMeal != hasTag) {
        err('$where: meal $meal and tag ${entry.value} disagree');
      }
    }
    if (tags.contains('махтай') && tags.contains('цагаан хоол')) {
      err('$where: both махтай and цагаан хоол');
    }

    final names = <String>[];
    if (ingredients.isEmpty) {
      err('$where: ingredients empty');
    }
    for (var j = 0; j < ingredients.length; j++) {
      final w = '$where ingredient $j';
      final ing = ingredients[j];
      if (ing is! Map<String, dynamic>) {
        err('$w: not an object');
        continue;
      }
      final keys = ing.keys.toSet();
      if (keys.length != ingredientKeys.length ||
          !keys.containsAll(ingredientKeys)) {
        final got = keys.toList()..sort();
        err('$w: keys must be ${ingredientKeys.toList()..sort()}, got $got');
        continue;
      }
      final name = ing['name'];
      final label = ing['label'];
      final note = ing['note'];
      final amount = ing['amount'];
      final unit = ing['unit'];
      if (name is! String ||
          label is! String ||
          note is! String ||
          amount is! num ||
          unit is! String) {
        err('$w: wrong types');
        continue;
      }
      names.add(name);
      if (name != canonical(name)) {
        err(
          '$w: name $name not normalized (lowercase, trimmed, single spaces)',
        );
      }
      if (!ingredientNamePattern.hasMatch(name)) {
        err('$w: name $name must be lowercase Mongolian Cyrillic words');
      }
      if (oldPepperPattern.hasMatch(name)) {
        err('$w: name uses the old pepper spelling');
      }
      for (final entry in <String, String>{
        'label': label,
        'note': note,
        'unit': unit,
      }.entries) {
        if (entry.value.trim().isEmpty) {
          err('$w: empty ${entry.key}');
        }
        if (latinPattern.hasMatch(entry.value)) {
          err('$w: latin letters in ${entry.key}: ${entry.value}');
        }
        if (oldPepperPattern.hasMatch(entry.value)) {
          err('$w: ${entry.key} uses the old pepper spelling');
        }
      }
      if (amount <= 0) {
        err('$w: amount must be > 0');
      }
      if (!units.contains(unit)) {
        err('$w: unit $unit not in $units');
      }
      if (countUnits.contains(unit) && baseServings > 0) {
        final perServing = amount / baseServings;
        if (perServing < minPerServingCount) {
          err(
            '$w: $amount $unit / $baseServings servings < $minPerServingCount per serving',
          );
        }
      }
    }
    final nameCounts = <String, int>{};
    for (final name in names) {
      nameCounts[name] = (nameCounts[name] ?? 0) + 1;
    }
    final duplicateNames = nameCounts.entries
        .where((entry) => entry.value > 1)
        .map((entry) => entry.key)
        .toList();
    if (duplicateNames.isNotEmpty) {
      err('$where: duplicate ingredient names $duplicateNames');
    }
    final ingredientSignature = names.join('|');
    ingredientSignatures[ingredientSignature] =
        (ingredientSignatures[ingredientSignature] ?? 0) + 1;

    var totalSeconds = 0;
    if (steps.isEmpty) {
      err('$where: steps empty');
    }
    for (var j = 0; j < steps.length; j++) {
      final w = '$where step ${j + 1}';
      final step = steps[j];
      if (step is! Map<String, dynamic>) {
        err('$w: not an object');
        continue;
      }
      final missing = stepKeys.where((key) => !step.containsKey(key)).toList()
        ..sort();
      final extraKeys =
          step.keys
              .where(
                (key) =>
                    !stepKeys.contains(key) && !stepOptionalKeys.contains(key),
              )
              .toList()
            ..sort();
      if (missing.isNotEmpty || extraKeys.isNotEmpty) {
        err('$w: missing $missing extra $extraKeys');
        continue;
      }
      for (final key in <String>['title', 'body', 'timeLabel']) {
        final value = step[key];
        if (value is! String || value.trim().isEmpty) {
          err('$w: empty $key');
        } else if (latinPattern.hasMatch(value)) {
          err('$w: latin letters in $key: $value');
        } else if (oldPepperPattern.hasMatch(value)) {
          err('$w: $key uses the old pepper spelling');
        }
      }
      final rawSeconds = step['timerSeconds'];
      if (rawSeconds != null && (rawSeconds is! int || rawSeconds <= 0)) {
        err('$w: timerSeconds must be null or a positive int');
        continue;
      }
      final int? seconds = rawSeconds as int?;
      if (seconds != null && seconds % 60 != 0) {
        err('$w: timerSeconds $seconds not whole minutes');
      }
      final expectedLabel = timeLabelFor(seconds);
      if (step['timeLabel'] != expectedLabel) {
        err(
          '$w: timeLabel ${step['timeLabel']} != $expectedLabel for timerSeconds $seconds',
        );
      }
      final body = step['body'];
      if (body is String) {
        stepBodies[body] = (stepBodies[body] ?? 0) + 1;
        if (rangePattern.hasMatch(body)) {
          err('$w: number range in body (timer must be exact): $body');
        }
        final stated = bodySeconds(body);
        if (stated.found && stated.seconds != seconds) {
          err(
            '$w: body states ${stated.seconds}s but timerSeconds is $seconds: $body',
          );
        }
      }
      totalSeconds += seconds ?? 0;
    }
    final stepSignature = steps
        .whereType<Map<String, dynamic>>()
        .map((step) => step['title'] ?? '')
        .join('|');
    stepSignatures[stepSignature] = (stepSignatures[stepSignature] ?? 0) + 1;

    final quick = tags.contains('хурдан');
    if (quick && totalSeconds > quickSeconds) {
      err(
        '$where: tagged хурдан but total timer ${totalSeconds}s > ${quickSeconds}s',
      );
    }
  }

  if (mongol != expectedMongolCount) {
    err(
      'expected $expectedMongolCount recipes with cuisine $mongolCuisine, found $mongol',
    );
  }
  for (final entry in ingredientSignatures.entries) {
    if (entry.value > 1) {
      err(
        '${entry.value} recipes share the same ingredient list: ${entry.key}',
      );
    }
  }
  for (final entry in stepSignatures.entries) {
    if (entry.value > 1) {
      err('${entry.value} recipes share the same step titles: ${entry.key}');
    }
  }
  for (final entry in stepBodies.entries) {
    if (entry.value > 1) {
      err('${entry.value} steps share the same body: ${entry.key}');
    }
  }

  return errors;
}

void _checkImageCredit(
  Map<String, dynamic> recipe,
  Object? image,
  String where,
  void Function(String message) err,
) {
  final credit = recipe['imageCredit'];
  if (image is! String) {
    if (recipe.containsKey('imageCredit') && credit != null) {
      err('$where: imageCredit requires a photo');
    }
    return;
  }
  if (credit is! Map) {
    err('$where: imageCredit must be an object');
    return;
  }
  final keys = credit.keys.map((key) => '$key').toSet();
  if (keys.length != imageCreditKeys.length ||
      !keys.containsAll(imageCreditKeys)) {
    final expected = imageCreditKeys.toList()..sort();
    err('$where: imageCredit keys must be $expected');
  }
  for (final key in imageCreditKeys) {
    final value = credit[key];
    if (value is! String || value.trim().isEmpty) {
      err('$where: imageCredit $key must be a non-empty string');
    }
  }
  for (final key in <String>['licenseUrl', 'sourceUrl']) {
    final value = credit[key];
    if (value is String && !value.startsWith('https://')) {
      err('$where: imageCredit $key must be an https URL');
    }
  }
}

Map<String, Map<String, String>> noticePhotoCredits(String notice) {
  final start = notice.indexOf('## Recipe photos');
  if (start < 0) {
    throw StateError('NOTICE.md is missing the Recipe photos section');
  }
  final credits = <String, Map<String, String>>{};
  final section = notice.substring(start);
  for (final block in section.split('\n### ').skip(1)) {
    if (block.startsWith('Recipes without a photo')) continue;
    final fields = <String, String>{};
    for (final line in block.split('\n')) {
      final match = RegExp(r'^- ([^:]+): (.+)$').firstMatch(line);
      if (match == null) continue;
      fields[match.group(1)!] = match.group(2)!;
    }
    final id = fields['recipeId'];
    if (id == null) continue;
    credits[id] = <String, String>{
      'author': fields['author'] ?? '',
      'license': fields['license'] ?? '',
      'licenseUrl': fields['license URL'] ?? '',
      'sourceUrl': fields['source page'] ?? '',
    };
  }
  return credits;
}

void _checkSource(
  Object? raw,
  String where,
  void Function(String message) err,
) {
  if (raw is! Map) {
    err('$where: source must be an object');
    return;
  }
  final keys = raw.keys.map((key) => '$key').toSet();
  if (keys.length != sourceKeys.length || !keys.containsAll(sourceKeys)) {
    final expected = sourceKeys.toList()..sort();
    err('$where: source keys must be $expected');
  }
  final title = raw['title'];
  if (title is! String || title.trim().isEmpty) {
    err('$where: source title must be a non-empty string');
  }
  if (raw['modified'] is! bool) {
    err('$where: source modified must be a bool');
  }
  final license = raw['license'];
  if (license is! String || !allowedLicenses.contains(license)) {
    err('$where: license $license is not allowed');
    return;
  }
  final url = raw['url'];
  final author = raw['author'];
  final licenseUrl = raw['licenseUrl'];
  if (license.startsWith('CC-')) {
    if (raw['modified'] != true) {
      err('$where: CC license requires modified must be true');
    }
    if (title is! String || !title.startsWith('Cookbook:')) {
      err('$where: CC source title must start with Cookbook:');
    }
    if (url is String) {
      final host = Uri.tryParse(url)?.host;
      if (host != 'en.wikibooks.org') {
        err('$where: CC source url host must be en.wikibooks.org');
      }
    }
    final expectedDeed = licenseUrls[license];
    if (expectedDeed != null && licenseUrl != expectedDeed) {
      err('$where: licenseUrl must match $license');
    }
  }
  if (license == 'MOGO-original') {
    if (raw['url'] != null) {
      err('$where: original recipe must not have a url');
    }
    if (raw['author'] != null) {
      err('$where: original recipe must not have an author');
    }
    if (raw['licenseUrl'] != null) {
      err('$where: original recipe must not have a licenseUrl');
    }
    if (raw['modified'] != false) {
      err('$where: original recipe modified must be false');
    }
    return;
  }
  if (url is! String || !sourcePattern.hasMatch(url)) {
    err('$where: license requires a source url');
  }
  if (author is! String || author.trim().isEmpty) {
    err('$where: license requires an author');
  }
  if (licenseUrl is! String || !sourcePattern.hasMatch(licenseUrl)) {
    err('$where: license requires a licenseUrl');
  }
}

bool _matchesRequiredType(String key, Object? value) {
  switch (key) {
    case 'id':
    case 'title':
    case 'blurb':
    case 'cuisine':
    case 'meal':
    case 'level':
      return value is String;
    case 'source':
      return value is Map;
    case 'kcal':
    case 'baseServings':
    case 'portions':
      return value is int;
    case 'tags':
    case 'ingredients':
    case 'steps':
      return value is List;
    default:
      return false;
  }
}

String canonical(String value) {
  return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
}

String timeLabelFor(int? seconds) {
  // Null is the no-countdown step. The demo's shortest timed step is 1 мин.
  if (seconds == null) return 'Бэлэн';
  final minutes = seconds ~/ 60;
  if (minutes < 60) return '$minutes мин';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours цаг' : '$hours цаг $rest мин';
}

final class DurationStatement {
  const DurationStatement({required this.seconds, required this.found});

  final int? seconds;
  final bool found;
}

DurationStatement bodySeconds(String body) {
  var total = 0.0;
  var found = false;
  for (final match in durationPattern.allMatches(body)) {
    final unit = match.group(2)!;
    // Python's `\b` is Unicode-aware. Dart's is ASCII-only, so `мин` is
    // kept only when the next character is not a letter, digit, or `_`.
    if (unit == 'мин' && _followedByWordChar(body, match.end)) continue;
    found = true;
    final number = double.parse(match.group(1)!.replaceAll(',', '.'));
    total += number * _unitSeconds[unit]!;
  }
  if (!found) return const DurationStatement(seconds: null, found: false);
  return DurationStatement(seconds: total.truncate(), found: true);
}

const _unitSeconds = <String, int>{
  'цаг': 3600,
  'минут': 60,
  'мин': 60,
  'секунд': 1,
};

bool _followedByWordChar(String text, int index) {
  if (index >= text.length) return false;
  final code = text.codeUnitAt(index);
  if (code == 0x5F) return true;
  if (code >= 0x30 && code <= 0x39) return true;
  final char = String.fromCharCode(code);
  return char.toLowerCase() != char.toUpperCase();
}
