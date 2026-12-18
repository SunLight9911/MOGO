import '../../core/state/mogo_user_state.dart';

/// Text for a scaled ingredient quantity on the recipe screen.
abstract final class MogoAmountLabel {
  /// Spoon and cup measures. A trace below ¼ is a pinch, not a decimal.
  static const Set<String> spoonUnits = <String>{
    'халбага',
    'цайны халбага',
    'аяга',
    'чимх',
  };

  /// Salt and black pepper. «хар перец» reaches this set through
  /// [mogoCanonicalName]. Other spices, including bay leaf, stay numeric.
  static const Set<String> saltAndSpices = <String>{'давс', 'хар чинжүү'};

  /// Whole amounts from 1 up round to the nearest number.
  /// A positive amount below 1 keeps a short decimal, or "<1" when two
  /// decimals would still collapse to 0.
  ///
  /// The recipe screen does not use this for grams, millilitres, or
  /// countable units. [line] shows «бага зэрэг» or a whole number instead.
  static String format(double amount) {
    if (amount <= 0) {
      return '0';
    }
    if (amount >= 1) {
      final whole = amount.round();
      return whole < 1 ? '1' : '$whole';
    }
    final trimmed = amount
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    if (trimmed.isEmpty || trimmed == '0') {
      return '<1';
    }
    return trimmed;
  }

  /// Amount plus unit.
  ///
  /// Countable units. A positive amount is a whole number, at least 1.
  static const Set<String> countUnits = <String>{
    'ш',
    'хумс',
    'зүсэм',
    'навч',
    'ширхэг',
  };

  /// Pieces, cloves, and slices are whole numbers, at least 1 when positive.
  /// Spoons and cups use ¼, ½, and ¾. A spoon or cup below ¼ is «чимх».
  /// A positive gram or millilitre below 1 is «бага зэрэг», with no unit.
  /// Salt and black pepper read «амтлах хэмжээгээр» only for a pinch, or for
  /// half a spoon or less. A larger spoon amount keeps the fraction.
  static String line(double amount, String unit, {String? name}) {
    if (amount > 0 && _isToTaste(amount, unit, name)) {
      return 'амтлах хэмжээгээр';
    }
    if (amount > 0 && countUnits.contains(unit)) {
      final rounded = amount.round();
      final pieces = rounded < 1 ? 1 : rounded;
      return '$pieces $unit';
    }
    if (amount > 0 && (unit == 'г' || unit == 'мл')) {
      if (amount < 1) {
        return 'бага зэрэг';
      }
      final whole = amount.round();
      final shown = whole < 1 ? 1 : whole;
      return '$shown $unit';
    }
    if (amount > 0 && _isSpoonOrCup(unit)) {
      if (amount < 0.25 - 1e-9) {
        return 'чимх';
      }
      return '${_formatQuarter(amount)} $unit';
    }
    final number = format(amount);
    return '$number $unit';
  }

  static bool _isToTaste(double amount, String unit, String? name) {
    if (name == null) {
      return false;
    }
    final key = mogoCanonicalName(name);
    if (!saltAndSpices.contains(key)) {
      return false;
    }
    if (unit == 'чимх') {
      return true;
    }
    return _isSpoon(unit) && amount <= 0.5 + 1e-9;
  }

  static bool _isSpoon(String unit) {
    return unit == 'халбага' || unit.contains('халбага');
  }

  static bool _isSpoonOrCup(String unit) {
    return spoonUnits.contains(unit) ||
        unit.contains('халбага') ||
        unit.contains('аяга');
  }

  /// Nearest quarter, written with ¼, ½, and ¾. At least ¼.
  static String _formatQuarter(double amount) {
    var quarters = (amount * 4).round();
    if (quarters < 1) {
      quarters = 1;
    }
    final whole = quarters ~/ 4;
    final remainder = quarters % 4;
    const glyphs = <String>['', '¼', '½', '¾'];
    if (whole == 0) {
      return glyphs[remainder];
    }
    if (remainder == 0) {
      return '$whole';
    }
    return '$whole${glyphs[remainder]}';
  }
}
