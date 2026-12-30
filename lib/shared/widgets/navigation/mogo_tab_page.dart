import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import 'mogo_app_bar.dart';

/// Tab root: cream background and a [MogoAppBar].
class MogoTabPage extends StatelessWidget {
  const MogoTabPage({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MogoPalette.of(context).background,
      appBar: MogoAppBar(title: title),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MogoSpacing.contentMax),
          child: child,
        ),
      ),
    );
  }
}
