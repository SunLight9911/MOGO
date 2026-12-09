import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/theme/colors/mogo_colors.dart';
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
    return MogoStatusLayout(
      icon: Icons.error_outline_rounded,
      iconColor: MogoColors.error,
      iconBackground: MogoColors.coralSoft,
      title: title,
      message: message,
      actionLabel: onRetry == null ? null : retryLabel,
      onAction: onRetry,
    );
  }
}
