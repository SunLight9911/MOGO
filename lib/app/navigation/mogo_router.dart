import 'package:flutter/material.dart';

import '../../core/constants/mogo_features.dart';

/// Screens pushed above the five tabs.
enum MogoPlace {
  recipe,
  cooking,
  search,
  pantry,
  addIngredient,
  assistant,
  preferences,
  premium,
  login,
  register,
}

class MogoLayer {
  const MogoLayer(this.place, {this.showNav = false, this.recipeId});

  final MogoPlace place;
  final bool showNav;

  /// Recipe this overlay was opened for. Inherited by the next layer when
  /// [MogoRouter.open] is called without its own id, so a cooking screen
  /// stays on the recipe underneath it.
  final String? recipeId;
}

/// Tab index plus a stack of Stitch screens opened from the shell.
class MogoRouter extends ChangeNotifier {
  int tabIndex = 0;
  final List<MogoLayer> stack = <MogoLayer>[];

  bool get showNav => stack.isEmpty || stack.last.showNav;

  bool get showAssistantButton {
    if (!MogoFeatures.showAssistant) {
      return false;
    }
    if (stack.isEmpty) {
      return tabIndex == MogoTabIndex.home ||
          tabIndex == MogoTabIndex.discover ||
          tabIndex == MogoTabIndex.profile;
    }
    return stack.last.place == MogoPlace.pantry;
  }

  void selectTab(int index) {
    if (index == tabIndex && stack.isEmpty) {
      return;
    }
    tabIndex = index;
    stack.clear();
    notifyListeners();
  }

  void open(MogoPlace place, {bool showNav = false, String? recipeId}) {
    final inherited = stack.isEmpty ? null : stack.last.recipeId;
    stack.add(
      MogoLayer(place, showNav: showNav, recipeId: recipeId ?? inherited),
    );
    notifyListeners();
  }

  void pop() {
    if (stack.isEmpty) {
      return;
    }
    stack.removeLast();
    notifyListeners();
  }
}

abstract final class MogoTabIndex {
  static const int home = 0;
  static const int discover = 1;
  static const int plan = 2;
  static const int grocery = 3;
  static const int profile = 4;
}

class MogoScope extends InheritedNotifier<MogoRouter> {
  const MogoScope({required MogoRouter router, required super.child, super.key})
    : super(notifier: router);

  static MogoRouter of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MogoScope>();
    assert(scope != null, 'MogoScope is missing above this widget.');
    return scope!.notifier!;
  }
}
