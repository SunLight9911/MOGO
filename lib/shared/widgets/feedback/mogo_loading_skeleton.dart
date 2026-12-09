import 'package:flutter/material.dart';

import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/radius/mogo_radius.dart';

/// Quiet placeholder block. Motion stops when the system asks for it.
class MogoLoadingSkeleton extends StatefulWidget {
  const MogoLoadingSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.radius = MogoRadius.sm,
  });

  final double width;
  final double height;
  final double radius;

  @override
  State<MogoLoadingSkeleton> createState() => _MogoLoadingSkeletonState();
}

class _MogoLoadingSkeletonState extends State<MogoLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: MogoColors.sand,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: SizedBox(width: widget.width, height: widget.height),
    );
    if (reduceMotion) {
      return box;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final slide = (_controller.value * 2) - 1;
            return LinearGradient(
              begin: Alignment(slide - 1, 0),
              end: Alignment(slide + 1, 0),
              colors: const [
                MogoColors.sand,
                MogoColors.cream,
                MogoColors.sand,
              ],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: box,
    );
  }
}
