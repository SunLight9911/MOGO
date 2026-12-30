import 'package:flutter/widgets.dart';

import '../colors/mogo_palette.dart';

/// Subtle elevation. Ordinary cards use a border instead of a shadow.
abstract final class MogoShadows {
  /// [MogoColors.text] (`#332C28`) at 8% opacity.
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(color: Color(0x14332C28), blurRadius: 12, offset: Offset(0, 3)),
  ];

  static List<BoxShadow> cardOf(MogoPalette palette) {
    return <BoxShadow>[
      BoxShadow(
        color: palette.shadow,
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
    ];
  }
}
