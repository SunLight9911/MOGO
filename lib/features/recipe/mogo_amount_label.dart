/// Text for a scaled ingredient quantity on the recipe screen.
abstract final class MogoAmountLabel {
  /// Spoon measures. A trace of these is a pinch, not "<1 халбага".
  static const Set<String> spoonUnits = <String>{'халбага', 'чимх'};

  /// Whole amounts round to the nearest number.
  /// A positive amount below 1 keeps a short decimal, or "<1" when two
  /// decimals would still collapse to 0.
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

  /// Amount plus unit. A trace of a spoon is shown as "чимх" on its own.
  static String line(double amount, String unit) {
    final number = format(amount);
    if (number == '<1' && spoonUnits.contains(unit)) {
      return 'чимх';
    }
    return '$number $unit';
  }
}
