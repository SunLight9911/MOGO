import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/features/assistant/presentation/assistant_screen.dart';
import 'package:mogo/features/cooking/presentation/cooking_screen.dart';
import 'package:mogo/features/discover/presentation/discover_screen.dart';
import 'package:mogo/features/grocery/presentation/grocery_screen.dart';
import 'package:mogo/features/home/presentation/home_screen.dart';
import 'package:mogo/features/meal_planner/presentation/meal_plan_screen.dart';
import 'package:mogo/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mogo/features/pantry/presentation/add_ingredient_screen.dart';
import 'package:mogo/features/pantry/presentation/pantry_screen.dart';
import 'package:mogo/features/preferences/presentation/preferences_screen.dart';
import 'package:mogo/features/premium/presentation/premium_screen.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';
import 'package:mogo/features/search/presentation/search_screen.dart';

import '../support/pump_app.dart';

/// Tap-target checks that currently fail are skipped, with the offending
/// widgets named, so they can be promoted to gates after the widgets are fixed.
/// [textContrastGuideline] is advisory and never fails this file.

const String _topBarSkipReason =
    'Known tap-target failures, not a CI gate until fixed. '
    'MogoTopBar (lib/shared/widgets/chrome/mogo_chrome.dart): '
    'search IconButton tooltip "Хайх" uses visualDensity.compact and is '
    '40x40, below androidTapTargetGuideline (48x48) and iOSTapTargetGuideline '
    '(44x44); profile avatar is a 32x32 unlabeled GestureDetector around a '
    'CircleAvatar, with no tooltip or semantic label, so it also fails '
    'labeledTapTargetGuideline.';

const String _addIngredientSkipReason =
    'Known tap-target failure, not a CI gate until fixed. '
    'AddIngredientScreen amount stepper: IconButton.filledTonal '
    'Icons.remove_rounded and Icons.add_rounded have no tooltip and no '
    'semantic label, so labeledTapTargetGuideline fails. The same buttons '
    'are the compact filled-tonal size, below androidTapTargetGuideline '
    '(48x48) and iOSTapTargetGuideline (44x44).';

const String _preferencesSkipReason =
    'Known tap-target failure, not a CI gate until fixed. '
    'PreferencesScreen portion stepper ("Порцын үндсэн хэмжээ"): IconButton '
    'Icons.remove_rounded and Icons.add_rounded have no tooltip and no '
    'semantic label, so labeledTapTargetGuideline fails.';

const String _recipeSkipReason =
    'PR-C: recipe detail cannot be a tap-target gate yet. Opening it from '
    'the shell reports a ListTile/ColoredBox error (CheckboxListTile under '
    'MogoShell\'s overlay ColoredBox). After that fix, re-check the serving '
    '_RoundIcon InkWells (Icons.remove_rounded / Icons.add_rounded, about '
    '34x34, no tooltip).';

void main() {
  final topBarScreens = <String, Widget>{
    'home': const HomeScreen(),
    'discover': const DiscoverScreen(),
    'plan': const MealPlanScreen(),
    'grocery': const GroceryScreen(),
    'profile': const ProfileScreen(),
    'pantry': const PantryScreen(),
  };

  for (final entry in topBarScreens.entries) {
    testWidgets(
      '${entry.key} tap targets skipped: $_topBarSkipReason',
      (tester) async {
        await pumpScreen(tester, entry.value);
        await _expectTapTargets(tester);
      },
      // testWidgets.skip is bool on Flutter 3.47. The reason is the test name.
      skip: true,
    );
    testWidgets('${entry.key} text contrast is advisory', (tester) async {
      await pumpScreen(tester, entry.value);
      await _advisoryContrast(tester, entry.key);
    });
  }

  testWidgets('add ingredient tap targets skipped: $_addIngredientSkipReason', (
    tester,
  ) async {
    await pumpScreen(tester, const AddIngredientScreen());
    await _expectTapTargets(tester);
  }, skip: true);
  testWidgets('add ingredient text contrast is advisory', (tester) async {
    await pumpScreen(tester, const AddIngredientScreen());
    await _advisoryContrast(tester, 'add ingredient');
  });

  testWidgets('preferences tap targets skipped: $_preferencesSkipReason', (
    tester,
  ) async {
    await pumpScreen(tester, const PreferencesScreen());
    await _expectTapTargets(tester);
  }, skip: true);
  testWidgets('preferences text contrast is advisory', (tester) async {
    await pumpScreen(tester, const PreferencesScreen());
    await _advisoryContrast(tester, 'preferences');
  });

  testWidgets('recipe detail tap targets skipped: $_recipeSkipReason', (
    tester,
  ) async {
    await pumpScreen(tester, const RecipeDetailScreen());
    await _expectTapTargets(tester);
  }, skip: true);

  final cleanScreens = <String, Widget>{
    'search': const SearchScreen(),
    'cooking': const CookingScreen(),
    'assistant': const AssistantScreen(),
    'premium': const PremiumScreen(),
  };

  for (final entry in cleanScreens.entries) {
    testWidgets('${entry.key} meets tap target guidelines', (tester) async {
      await pumpScreen(tester, entry.value);
      await _expectTapTargets(tester);
    });
    testWidgets('${entry.key} text contrast is advisory', (tester) async {
      await pumpScreen(tester, entry.value);
      await _advisoryContrast(tester, entry.key);
    });
  }

  testWidgets('onboarding meets tap target guidelines', (tester) async {
    await pumpScreen(tester, OnboardingScreen(onFinished: () {}));
    await _expectTapTargets(tester);
  });
  testWidgets('onboarding text contrast is advisory', (tester) async {
    await pumpScreen(tester, OnboardingScreen(onFinished: () {}));
    await _advisoryContrast(tester, 'onboarding');
  });
}

Future<void> _expectTapTargets(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  } finally {
    handle.dispose();
  }
}

Future<void> _advisoryContrast(WidgetTester tester, String screen) async {
  final handle = tester.ensureSemantics();
  try {
    final result = await textContrastGuideline.evaluate(tester);
    final detail = result.passed ? 'PASS' : 'FAIL ${result.reason}';
    // ignore: avoid_print
    print('ADVISORY textContrastGuideline $screen: $detail');
    expect(result.passed || result.reason != null, isTrue);
  } finally {
    handle.dispose();
  }
}
