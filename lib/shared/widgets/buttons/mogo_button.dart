import 'package:flutter/material.dart';

import '../../../core/constants/mogo_copy.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import 'mogo_pressable.dart';

enum _MogoButtonKind { primary, secondary, outlined, text }

/// Coral filled action. The label stays white.
class MogoPrimaryButton extends StatelessWidget {
  const MogoPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return _MogoLabeledButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      expanded: expanded,
      kind: _MogoButtonKind.primary,
    );
  }
}

/// Soft coral action with a coral-dark label.
class MogoSecondaryButton extends StatelessWidget {
  const MogoSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return _MogoLabeledButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      expanded: expanded,
      kind: _MogoButtonKind.secondary,
    );
  }
}

/// White or transparent action with a hairline border.
class MogoOutlinedButton extends StatelessWidget {
  const MogoOutlinedButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return _MogoLabeledButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      expanded: expanded,
      kind: _MogoButtonKind.outlined,
    );
  }
}

/// Text action with no container.
class MogoTextButton extends StatelessWidget {
  const MogoTextButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    return _MogoLabeledButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      isLoading: isLoading,
      expanded: expanded,
      kind: _MogoButtonKind.text,
    );
  }
}

class _ButtonColors {
  const _ButtonColors({
    required this.background,
    required this.foreground,
    this.borderColor,
    this.borderWidth = 1,
  });

  final Color background;
  final Color foreground;
  final Color? borderColor;
  final double borderWidth;
}

class _MogoLabeledButton extends StatefulWidget {
  const _MogoLabeledButton({
    required this.label,
    required this.kind,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.expanded = false,
  });

  final String label;
  final _MogoButtonKind kind;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  State<_MogoLabeledButton> createState() => _MogoLabeledButtonState();
}

class _MogoLabeledButtonState extends State<_MogoLabeledButton> {
  bool _pressed = false;

  _ButtonColors _colors({required bool enabled, required bool pressed}) {
    if (!enabled) {
      return switch (widget.kind) {
        _MogoButtonKind.text => const _ButtonColors(
          background: Colors.transparent,
          foreground: MogoColors.textMuted,
        ),
        _MogoButtonKind.outlined => const _ButtonColors(
          background: MogoColors.white,
          foreground: MogoColors.textMuted,
          borderColor: MogoColors.sand,
        ),
        _ => const _ButtonColors(
          background: MogoColors.sand,
          foreground: MogoColors.textMuted,
        ),
      };
    }

    return switch (widget.kind) {
      _MogoButtonKind.primary => _ButtonColors(
        background: pressed ? MogoColors.coralDark : MogoColors.coral,
        foreground: MogoColors.white,
      ),
      _MogoButtonKind.secondary => _ButtonColors(
        background: pressed
            ? Color.alphaBlend(
                MogoColors.coral.withValues(alpha: 0.14),
                MogoColors.coralSoft,
              )
            : MogoColors.coralSoft,
        foreground: MogoColors.coralDark,
      ),
      _MogoButtonKind.outlined => _ButtonColors(
        background: pressed ? MogoColors.coralSoft : MogoColors.white,
        foreground: pressed ? MogoColors.coralDark : MogoColors.text,
        borderColor: pressed ? MogoColors.coral : MogoColors.border,
        borderWidth: pressed ? 1.5 : 1,
      ),
      _MogoButtonKind.text => _ButtonColors(
        background: pressed ? MogoColors.coralSoft : Colors.transparent,
        foreground: MogoColors.coralDark,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.isLoading;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final colors = _colors(enabled: enabled, pressed: _pressed && enabled);
    final minHeight = widget.kind == _MogoButtonKind.text ? 48.0 : 52.0;
    final horizontalPadding = widget.kind == _MogoButtonKind.text
        ? MogoSpacing.space12
        : MogoSpacing.space20;
    final labelText = Text(
      widget.label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: MogoTypography.button.copyWith(color: colors.foreground),
    );

    final labelRow = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 20, color: colors.foreground),
          const SizedBox(width: MogoSpacing.space8),
        ],
        if (widget.expanded) Flexible(child: labelText) else labelText,
      ],
    );

    return MogoPressable(
      onPressed: widget.onPressed,
      enabled: enabled,
      onHighlightChanged: (highlighted) =>
          setState(() => _pressed = highlighted),
      borderRadius: MogoRadius.buttonAll,
      semanticLabel: widget.isLoading
          ? '${widget.label}. ${MogoCopy.loading}'
          : widget.label,
      excludeChildSemantics: true,
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduceMotion ? 0 : 120),
        curve: Curves.easeOut,
        width: widget.expanded ? double.infinity : null,
        constraints: BoxConstraints(minHeight: minHeight),
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: MogoSpacing.space12,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: MogoRadius.buttonAll,
          border: colors.borderColor == null
              ? null
              : Border.all(
                  color: colors.borderColor!,
                  width: colors.borderWidth,
                ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Opacity(opacity: widget.isLoading ? 0 : 1, child: labelRow),
            if (widget.isLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.foreground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
