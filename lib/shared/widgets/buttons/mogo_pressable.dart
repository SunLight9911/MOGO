import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_palette.dart';

/// Press scale and a focus ring, without a Material ripple.
class MogoPressable extends StatefulWidget {
  const MogoPressable({
    super.key,
    required this.child,
    required this.onPressed,
    required this.borderRadius,
    this.enabled = true,
    this.semanticLabel,
    this.selected,
    this.excludeChildSemantics = false,
    this.inMutuallyExclusiveGroup = false,
    this.onHighlightChanged,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final BorderRadius borderRadius;
  final bool enabled;
  final String? semanticLabel;
  final bool? selected;
  final bool excludeChildSemantics;
  final bool inMutuallyExclusiveGroup;
  final ValueChanged<bool>? onHighlightChanged;

  @override
  State<MogoPressable> createState() => _MogoPressableState();
}

class _MogoPressableState extends State<MogoPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final palette = MogoPalette.of(context);
    final canPress = widget.enabled && widget.onPressed != null;
    Widget content = AnimatedScale(
      scale: _pressed && canPress && !reduceMotion ? 0.98 : 1,
      duration: Duration(milliseconds: reduceMotion ? 0 : 120),
      child: widget.child,
    );
    if (widget.excludeChildSemantics) {
      content = ExcludeSemantics(child: content);
    }

    return Semantics(
      button: true,
      enabled: canPress,
      selected: widget.selected,
      label: widget.semanticLabel,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: canPress ? widget.onPressed : null,
          onHighlightChanged: canPress
              ? (highlighted) {
                  setState(() => _pressed = highlighted);
                  widget.onHighlightChanged?.call(highlighted);
                }
              : null,
          borderRadius: widget.borderRadius,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: palette.coral.withValues(alpha: 0.06),
          focusColor: palette.coralSoft,
          child: content,
        ),
      ),
    );
  }
}
