/// Text for a scaled ingredient quantity on the recipe screen.
abstract final class MogoAmountLabel {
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
}
