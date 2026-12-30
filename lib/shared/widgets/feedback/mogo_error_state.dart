import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/theme/colors/mogo_palette.dart';
import 'mogo_status_layout.dart';

/// Error message with an icon and a retry action.
///
/// Color is never the only signal.
class MogoErrorState extends StatelessWidget {
  const MogoErrorState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel = MogoCopy.retry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final palette = MogoPalette.of(context);
    return MogoStatusLayout(
      icon: Icons.error_outline_rounded,
      iconColor: palette.error,
      iconBackground: palette.coralSoft,
      title: title,
      message: message,
      actionLabel: onRetry == null ? null : retryLabel,
      onAction: onRetry,
    );
  }
}
