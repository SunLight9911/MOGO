import 'package:flutter/material.dart';

import '../../core/constants/mogo_copy.dart';

/// Primary destinations. Order matches the bottom bar from left to right.
enum MogoTab {
  home,
  discover,
  plan,
  grocery,
  profile;

  String get label {
    return switch (this) {
      MogoTab.home => MogoCopy.navHome,
      MogoTab.discover => MogoCopy.navDiscover,
      MogoTab.plan => MogoCopy.navPlan,
      MogoTab.grocery => MogoCopy.navGrocery,
      MogoTab.profile => MogoCopy.navProfile,
    };
  }

  IconData get icon {
    return switch (this) {
      MogoTab.home => Icons.cottage_rounded,
      MogoTab.discover => Icons.explore_rounded,
      MogoTab.plan => Icons.calendar_month_rounded,
      MogoTab.grocery => Icons.shopping_basket_rounded,
      MogoTab.profile => Icons.account_circle_rounded,
    };
  }

  String get semanticLabel => label;

  Key get navKey => Key('mogo-nav-$name');
}
