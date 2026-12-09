import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';

/// Labeled field. The label, helper, and error sit outside the box.
class MogoTextField extends StatelessWidget {
  const MogoTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.helper,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.enabled = true,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? helper;
  final String? error;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool enabled;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null && error!.isNotEmpty;
    const radius = MogoRadius.buttonAll;
    const border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: MogoColors.border),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: MogoTypography.label.copyWith(color: MogoColors.text),
          ),
          const SizedBox(height: MogoSpacing.space8),
        ],
        TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: MogoTypography.bodyLarge.copyWith(
            color: enabled ? MogoColors.text : MogoColors.textMuted,
          ),
          cursorColor: MogoColors.coralDark,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: MogoTypography.bodyLarge.copyWith(
              color: MogoColors.textMuted,
            ),
            filled: true,
            fillColor: enabled ? MogoColors.white : MogoColors.sand,
            isDense: false,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: MogoSpacing.space16,
              vertical: MogoSpacing.space16,
            ),
            constraints: const BoxConstraints(minHeight: 52),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            prefixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 48,
              minHeight: 48,
            ),
            border: border,
            enabledBorder: border,
            focusedBorder: const OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: MogoColors.coral, width: 1.5),
            ),
            disabledBorder: const OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: MogoColors.sand),
            ),
            errorBorder: const OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: MogoColors.error),
            ),
            focusedErrorBorder: const OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: MogoColors.error, width: 1.5),
            ),
            errorText: hasError ? error : null,
            errorStyle: MogoTypography.caption.copyWith(
              color: MogoColors.error,
            ),
            helperText: hasError ? null : helper,
            helperStyle: MogoTypography.caption.copyWith(
              color: MogoColors.textSecondary,
            ),
            floatingLabelBehavior: FloatingLabelBehavior.never,
          ),
        ),
      ],
    );
  }
}
