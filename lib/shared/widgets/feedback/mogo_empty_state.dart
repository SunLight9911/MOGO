import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import 'mogo_status_layout.dart';

/// Centered empty content with an optional action.
class MogoEmptyState extends StatelessWidget {
  const MogoEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.restaurant_rounded,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return MogoStatusLayout(
      icon: icon,
      iconColor: MogoColors.sageDark,
      iconBackground: MogoColors.mint,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
