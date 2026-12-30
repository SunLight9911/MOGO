import 'package:flutter/widgets.dart';

/// 4 dp spacing scale from the design system.
abstract final class MogoSpacing {
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;
  static const double space48 = 48;

  static const double screen = 20;
  static const double screenCompact = 16;
  static const double card = 16;
  static const double section = 24;
  static const double contentMax = 640;

  /// Minimum tap target on both axes.
  static const double tapTarget = 48;

  /// Horizontal screen padding. Compact phones use 16 dp.
  static double screenOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width < 360 ? screenCompact : screen;
  }
}
