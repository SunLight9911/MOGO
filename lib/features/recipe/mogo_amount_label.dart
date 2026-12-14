/// Text for a scaled ingredient quantity on the recipe screen.
abstract final class MogoAmountLabel {
  /// Spoon and cup measures. A trace below ¼ is a pinch, not a decimal.
  static const Set<String> spoonUnits = <String>{
    'халбага',
    'цайны халбага',
    'аяга',
    'чимх',
  };

  /// Salt and spices are shown to taste, not as a scaled number.
  ///
  /// Bell pepper («амтат чинжүү») and dried chilies stay measurable.
  static const Set<String> saltAndSpices = <String>{
    'давс',
    'хар чинжүү',
    'зира',
    'паприка',
    'карри нунтаг',
    'орегано',
    'шанцай',
    'задь',
    'лаврын навч',
  };

  /// Whole amounts from 1 up round to the nearest number.
  /// A positive amount below 1 keeps a short decimal, or "<1" when two
  /// decimals would still collapse to 0. Grams and millilitres use this.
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
  /// Pieces («ш») are whole numbers, at least 1 when the amount is positive.
  /// Spoons and cups use ¼, ½, and ¾. A spoon or cup below ¼ is «чимх».
  /// Salt and spices, matched by [name], read «амтлах хэмжээгээр».
  static String line(double amount, String unit, {String? name}) {
    if (amount > 0 && _isSaltOrSpice(name)) {
      return 'амтлах хэмжээгээр';
    }
    if (amount > 0 && unit == 'ш') {
      final rounded = amount.round();
      final pieces = rounded < 1 ? 1 : rounded;
      return '$pieces $unit';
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

  static bool _isSaltOrSpice(String? name) {
    if (name == null) {
      return false;
    }
    final key = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return saltAndSpices.contains(key);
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
