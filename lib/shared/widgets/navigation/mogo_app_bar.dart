import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';

/// Cream app bar with optional back navigation and actions.
class MogoAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MogoAppBar({
    super.key,
    required this.title,
    this.actions = const <Widget>[],
    this.showBack = false,
  });

  final String title;
  final List<Widget> actions;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final horizontal = MogoSpacing.screenOf(context);
    final titleWidget = showBack
        ? Text(title, style: MogoTypography.h3)
        : Align(
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MogoSpacing.contentMax,
              ),
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontal),
                  child: Text(title, style: MogoTypography.h3),
                ),
              ),
            ),
          );

    final palette = MogoPalette.of(context);
    return AppBar(
      automaticallyImplyLeading: showBack,
      titleSpacing: showBack ? null : 0,
      title: titleWidget,
      actions: actions,
      backgroundColor: palette.background,
      foregroundColor: palette.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    );
  }
}
