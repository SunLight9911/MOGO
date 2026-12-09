import 'package:flutter/material.dart';

import '../../../app/navigation/mogo_tab.dart';
import '../../../core/theme/colors/mogo_colors.dart';
import '../../../core/theme/spacing/mogo_spacing.dart';
import '../../../core/theme/typography/mogo_typography.dart';
import '../buttons/mogo_pressable.dart';

/// Five-destination bar matching the Stitch shell.
class MogoBottomNavigation extends StatelessWidget {
  const MogoBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onChanged,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = Duration(milliseconds: reduceMotion ? 0 : 160);

    return Material(
      color: MogoColors.cream.withValues(alpha: 0.96),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: MogoColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: MogoSpacing.space4,
              vertical: MogoSpacing.space4,
            ),
            child: Row(
              children: [
                for (final tab in MogoTab.values)
                  Expanded(
                    child: _NavItem(
                      tab: tab,
                      selected: currentIndex == tab.index,
                      duration: duration,
                      onTap: () => onChanged(tab.index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final MogoTab tab;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? MogoColors.coral : MogoColors.textMuted;
    return MogoPressable(
      key: tab.navKey,
      onPressed: onTap,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      semanticLabel: tab.semanticLabel,
      excludeChildSemantics: true,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: duration,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(tab.icon, size: 24, color: color),
                  if (tab == MogoTab.grocery)
                    Positioned(
                      right: -10,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: const BoxDecoration(
                          color: MogoColors.coral,
                          borderRadius: BorderRadius.all(Radius.circular(99)),
                        ),
                        child: const Text(
                          '3',
                          style: TextStyle(
                            color: MogoColors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Nunito Sans',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                maxLines: 1,
                style: MogoTypography.caption.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
