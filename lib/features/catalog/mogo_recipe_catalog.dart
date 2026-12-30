import 'dart:convert';

import 'package:flutter/services.dart';

import '../../core/state/mogo_user_state.dart';
import 'mogo_recipe.dart';

/// The shipped recipe catalog, loaded from `content/recipes/recipes.json`.
abstract final class MogoRecipeCatalog {
  static const assetPath = 'content/recipes/recipes.json';

  /// Reads the Flutter asset. Call this from the app, not from a fixture
  /// that already has the JSON string.
  ///
  /// The JSON is decoded here. [AssetBundle.loadString] sends payloads over
  /// 50 KB to another isolate, and that isolate does not finish in widget tests.
  static Future<List<MogoRecipe>> load() async {
    final data = await rootBundle.load(assetPath);
    final raw = utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return parse(raw);
  }

  /// Parses the catalog document. Throws [FormatException] when the
  /// document is not the recipe array the app can cook from.
  static List<MogoRecipe> parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Recipe catalog must be a JSON array.');
    }
    if (decoded.isEmpty) {
      throw const FormatException('Recipe catalog is empty.');
    }
    final recipes = <MogoRecipe>[for (final item in decoded) _recipe(item)];
    final ids = <String>{};
    for (final recipe in recipes) {
      if (!ids.add(recipe.id)) {
        throw FormatException('Duplicate recipe id ${recipe.id}.');
      }
    }
    return List<MogoRecipe>.unmodifiable(recipes);
  }

  /// Prefers [id] when it is still unused, then a recipe of [meal], then
  /// the next unused recipe. Screens use this so a missing demo id does
  /// not crash once the catalog is the JSON batch.
  static MogoRecipe pick(
    List<MogoRecipe> recipes, {
    required String id,
    String? meal,
    Set<String>? used,
  }) {
    if (recipes.isEmpty) {
      throw ArgumentError.value(recipes, 'recipes', 'Recipe catalog is empty.');
    }
    final seen = used ?? <String>{};
    for (final recipe in recipes) {
      if (recipe.id == id && seen.add(recipe.id)) {
        return recipe;
      }
    }
    if (meal != null) {
      for (final recipe in recipes) {
        if (recipe.meal == meal && seen.add(recipe.id)) {
          return recipe;
        }
      }
    }
    for (final recipe in recipes) {
      if (seen.add(recipe.id)) {
        return recipe;
      }
    }
    return recipes.first;
  }
}

MogoRecipe _recipe(Object? raw) {
  if (raw is! Map) {
    throw const FormatException('A recipe must be a JSON object.');
  }
  final map = raw.map((key, value) => MapEntry(key.toString(), value));
  final id = _text(map['id'], 'recipe id');
  final baseServings = _int(map['baseServings'], '$id baseServings');
  if (baseServings < 1) {
    throw FormatException('$id baseServings must be positive.');
  }
  final portions = _int(map['portions'], '$id portions');
  final ingredients = _list(map['ingredients'], '$id ingredients');
  final steps = _list(map['steps'], '$id steps');
  if (ingredients.isEmpty || steps.isEmpty) {
    throw FormatException('$id needs ingredients and steps.');
  }
  final image = map['image'];
  return MogoRecipe(
    id: id,
    title: _text(map['title'], '$id title'),
    blurb: _text(map['blurb'], '$id blurb'),
    cuisine: _text(map['cuisine'], '$id cuisine'),
    meal: _text(map['meal'], '$id meal'),
    level: _text(map['level'], '$id level'),
    kcal: _int(map['kcal'], '$id kcal'),
    portions: '$portions хүний порц',
    baseServings: baseServings,
    image: image is String && image.trim().isNotEmpty ? image.trim() : null,
    tags: <String>[
      for (final tag in _list(map['tags'], '$id tags')) _text(tag, '$id tag'),
    ],
    ingredients: <MogoIngredient>[
      for (final item in ingredients) _ingredient(item, id),
    ],
    steps: <MogoRecipeStep>[for (final item in steps) _step(item, id)],
    source: _source(map['source'], id),
    imageCredit: _imageCredit(map['imageCredit']),
  );
}

MogoIngredient _ingredient(Object? raw, String id) {
  final map = _object(raw, '$id ingredient');
  final amount = map['amount'];
  if (amount is! num || amount <= 0) {
    throw FormatException('$id ingredient amount must be a positive number.');
  }
  return MogoIngredient(
    name: mogoCanonicalName(_text(map['name'], '$id ingredient name')),
    label: _text(map['label'], '$id ingredient label'),
    note: _text(map['note'], '$id ingredient note'),
    amount: amount.toDouble(),
    unit: _text(map['unit'], '$id ingredient unit'),
  );
}

MogoRecipeStep _step(Object? raw, String id) {
  final map = _object(raw, '$id step');
  final timer = map['timerSeconds'];
  if (timer != null && timer is! int) {
    throw FormatException('$id timerSeconds must be an integer or null.');
  }
  final tip = map['tip'];
  if (tip != null && tip is! String) {
    throw FormatException('$id step tip must be a string or null.');
  }
  return MogoRecipeStep(
    title: _text(map['title'], '$id step title'),
    body: _text(map['body'], '$id step body'),
    timeLabel: _text(map['timeLabel'], '$id timeLabel'),
    timerSeconds: timer as int?,
    tip: tip as String?,
  );
}

/// Optional photo credit. Absent, null, or incomplete values never throw.
MogoImageCredit? _imageCredit(Object? raw) {
  if (raw is! Map) {
    return null;
  }
  final map = raw.map((key, value) => MapEntry(key.toString(), value));
  final credit = MogoImageCredit(
    author: _creditText(map['author']),
    license: _creditText(map['license']),
    licenseUrl: _httpUrl(map['licenseUrl']),
    sourceUrl: _httpUrl(map['sourceUrl']),
  );
  return credit.isDisplayable ? credit : null;
}

String? _creditText(Object? raw) {
  if (raw is! String) {
    return null;
  }
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

String? _httpUrl(Object? raw) {
  final text = _creditText(raw);
  if (text == null) {
    return null;
  }
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) {
    return null;
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return null;
  }
  return text;
}

MogoRecipeSource _source(Object? raw, String id) {
  final map = _object(raw, '$id source');
  return MogoRecipeSource(
    title: _text(map['title'], '$id source title'),
    url: _optionalText(map['url'], '$id source url'),
    author: _optionalText(map['author'], '$id source author'),
    license: _text(map['license'], '$id source license'),
    licenseUrl: _optionalText(map['licenseUrl'], '$id source licenseUrl'),
    modified: map['modified'] == true,
  );
}

Map<String, Object?> _object(Object? raw, String where) {
  if (raw is! Map) {
    throw FormatException('$where must be an object.');
  }
  return raw.map((key, value) => MapEntry(key.toString(), value));
}

List<Object?> _list(Object? raw, String where) {
  if (raw is! List) {
    throw FormatException('$where must be a list.');
  }
  return raw;
}

String _text(Object? raw, String where) {
  if (raw is! String || raw.trim().isEmpty) {
    throw FormatException('$where must be a non-empty string.');
  }
  return raw.trim();
}

String? _optionalText(Object? raw, String where) {
  if (raw == null) {
    return null;
  }
  if (raw is! String) {
    throw FormatException('$where must be a string or null.');
  }
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

int _int(Object? raw, String where) {
  if (raw is! int) {
    throw FormatException('$where must be an integer.');
  }
  return raw;
}
