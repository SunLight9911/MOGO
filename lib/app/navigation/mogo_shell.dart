import 'package:flutter/material.dart';

import '../../core/state/mogo_store.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/cooking/presentation/cooking_screen.dart';
import '../../features/discover/presentation/discover_screen.dart';
import '../../features/grocery/presentation/grocery_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/meal_planner/presentation/meal_plan_screen.dart';
import '../../features/pantry/presentation/add_ingredient_screen.dart';
import '../../features/pantry/presentation/pantry_screen.dart';
import '../../features/preferences/presentation/preferences_screen.dart';
import '../../features/premium/presentation/premium_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/recipe/presentation/recipe_detail_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../shared/widgets/chrome/mogo_chrome.dart';
import '../../shared/widgets/navigation/mogo_bottom_navigation.dart';
import 'mogo_router.dart';

/// Keeps each tab alive and opens Stitch screens above them.
class MogoShell extends StatelessWidget {
  const MogoShell({super.key});

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    DiscoverScreen(),
    MealPlanScreen(),
    GroceryScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final router = MogoScope.of(context);
    return PopScope(
      canPop: router.stack.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          router.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          fit: StackFit.expand,
          children: [
            IndexedStack(
              index: router.tabIndex,
              sizing: StackFit.expand,
              children: _pages,
            ),
            for (var i = 0; i < router.stack.length; i++)
              _LayerTransition(
                key: ValueKey(
                  '${router.stack[i].place}-${router.stack[i].recipeId}-$i',
                ),
                child: Material(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: _layerPage(context, router.stack[i]),
                ),
              ),
          ],
        ),
        floatingActionButton: router.showAssistantButton
            ? const MogoAiButton()
            : null,
        bottomNavigationBar: router.showNav
            ? MogoBottomNavigation(
                currentIndex: router.tabIndex,
                onChanged: router.selectTab,
              )
            : null,
      ),
    );
  }

  Widget _layerPage(BuildContext context, MogoLayer layer) {
    final recipeId =
        layer.recipeId ?? MogoStoreScope.read(context).recipes.first.id;
    return switch (layer.place) {
      MogoPlace.recipe => RecipeDetailScreen(
        key: ValueKey('recipe-$recipeId'),
        recipeId: recipeId,
      ),
      MogoPlace.cooking => CookingScreen(
        key: ValueKey('cooking-$recipeId'),
        recipeId: recipeId,
      ),
      MogoPlace.search => const SearchScreen(),
      MogoPlace.pantry => const PantryScreen(),
      MogoPlace.addIngredient => const AddIngredientScreen(),
      MogoPlace.assistant => const AssistantScreen(),
      MogoPlace.preferences => const PreferencesScreen(),
      MogoPlace.premium => const PremiumScreen(),
      MogoPlace.login => const LoginScreen(),
      MogoPlace.register => const RegisterScreen(),
    };
  }
}

class _LayerTransition extends StatefulWidget {
  const _LayerTransition({super.key, required this.child});

  final Widget child;

  @override
  State<_LayerTransition> createState() => _LayerTransitionState();
}

class _LayerTransitionState extends State<_LayerTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _offset;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _offset = Tween<Offset>(
      begin: const Offset(0.04, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}
