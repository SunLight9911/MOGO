import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_palette.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_button.dart';

/// Shared centered message used by empty and error states.
class MogoStatusLayout extends StatelessWidget {
  const MogoStatusLayout({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = MogoSpacing.screenOf(context);
        final available = constraints.maxHeight.isFinite
            ? constraints.maxHeight - padding * 2
            : 0.0;
        final minHeight = available < 0 ? 0.0 : available;
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: iconBackground,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(
                      width: 72,
                      height: 72,
                      child: Center(
                        child: Icon(icon, size: 32, color: iconColor),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: MogoSpacing.space20),
                Text(
                  title,
                  style: MogoTypography.h2.copyWith(color: palette.text),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: MogoSpacing.space8),
                Text(
                  message,
                  style: MogoTypography.body.copyWith(
                    color: palette.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null) ...[
                  const SizedBox(height: MogoSpacing.space24),
                  MogoPrimaryButton(label: actionLabel!, onPressed: onAction),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
