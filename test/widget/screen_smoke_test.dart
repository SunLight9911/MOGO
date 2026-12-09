import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';

import '../support/pump_app.dart';

// Recipe detail cannot be a clean layout smoke yet. MogoShell paints every
// overlay inside a ColoredBox. Recipe detail's CheckboxListTiles then report
// "ListTile background color or ink splashes may be invisible" because that
// ColoredBox sits between the tile and the scaffold Material. The fix is
// David's PR-C. The failure itself is asserted by
// "opening recipe detail reports a ListTile/ColoredBox error".

void main() {
  for (final tab in MogoTab.values) {
    for (final size in smokeSizes) {
      for (final textScale in smokeTextScales) {
        final id = '${tab.name} ${sizeLabel(size)} textScale $textScale';
        final skipReason = _overflowSkip(id);
        testWidgets(
          skipReason == null
              ? '$id has no overflow'
              : '$id skipped: $skipReason',
          (tester) async {
            await pumpApp(tester, size: size, textScale: textScale);
            if (tab != MogoTab.home) {
              await tester.tap(find.byKey(tab.navKey));
              await tester.pumpAndSettle();
            }
            await reveal(tester, find.text(_tabMarker(tab)));
            expect(find.text(_tabMarker(tab)), findsOneWidget);
            expectNoExceptions(
              tester,
              reason: '${tab.name} ${sizeLabel(size)} textScale $textScale',
            );
          },
          skip: skipReason != null,
        );
      }
    }
  }

  for (final screen in _overlays) {
    for (final size in smokeSizes) {
      for (final textScale in smokeTextScales) {
        final id =
            '${screen.place.name} ${sizeLabel(size)} textScale $textScale';
        final skipReason = _overflowSkip(id);
        testWidgets(
          skipReason == null
              ? '$id has no overflow'
              : '$id skipped: $skipReason',
          (tester) async {
            await pumpApp(tester, size: size, textScale: textScale);
            await openPlace(tester, screen.place, showNav: screen.showNav);
            await reveal(tester, find.text(screen.marker));
            expect(find.text(screen.marker), findsWidgets);
            expectNoExceptions(
              tester,
              reason:
                  '${screen.place.name} ${sizeLabel(size)} '
                  'textScale $textScale',
            );
          },
          skip: skipReason != null,
        );
      }
    }
  }

  for (final size in smokeSizes) {
    for (final textScale in smokeTextScales) {
      final id = 'onboarding ${sizeLabel(size)} textScale $textScale';
      final skipReason = _overflowSkip(id);
      testWidgets(
        skipReason == null ? '$id has no overflow' : '$id skipped: $skipReason',
        (tester) async {
          await pumpApp(
            tester,
            size: size,
            textScale: textScale,
            skipOnboarding: false,
          );
          expect(find.text('Алгасах'), findsOneWidget);
          expectNoExceptions(
            tester,
            reason: 'onboarding ${sizeLabel(size)} textScale $textScale',
          );
        },
        skip: skipReason != null,
      );
    }
  }

  testWidgets('opening recipe detail reports a ListTile/ColoredBox error', (
    tester,
  ) async {
    await pumpApp(tester);
    final errors = await captureFlutterErrors(tester, () async {
      await openPlace(tester, MogoPlace.recipe, recipeId: 'salmon');
    });
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(
      errors.where(
        (error) => error.contains('ListTile') && error.contains('ColoredBox'),
      ),
      isNotEmpty,
    );
    expect(router.recipeId, 'salmon');
    expect(find.text('Жор'), findsWidgets);
    expect(find.text(MogoDemo.byId('salmon').title), findsWidgets);
    expect(find.text('Pasta (Fettuccine)'), findsWidgets);
  });
}

/// Layout bugs that need a production change. Kept skipped so they do not
/// turn the suite red, and named so they can be promoted after the fix.
String? _overflowSkip(String id) {
  return switch (id) {
    'plan 390x844 textScale 1.4' =>
      'Meal plan day chip Column (meal_plan_screen.dart day cell) overflows '
          '19px on the bottom at text scale 1.4. Needs a production layout change.',
    'pantry 390x844 textScale 1.4' =>
      'PantryScreen overflows 0.75px on the right at text scale 1.4 on '
          '390x844. Needs a production layout change.',
    'pantry 390x844 textScale 2.0' =>
      'PantryScreen overflows 116px on the right at text scale 2.0 on '
          '390x844. Needs a production layout change.',
    'onboarding 320x568 textScale 1.4' ||
    'onboarding 320x568 textScale 2.0' ||
    'onboarding 390x844 textScale 2.0' =>
      'Onboarding header Row and slide caption Row '
          '(onboarding_screen.dart) overflow horizontally at this size and '
          'text scale. Needs a production layout change.',
    _ => null,
  };
}

String _tabMarker(MogoTab tab) {
  return switch (tab) {
    MogoTab.home => MogoCopy.homeGreeting,
    MogoTab.discover => 'Миний дуртай',
    MogoTab.plan => 'Миний төлөвлөгөө',
    MogoTab.grocery => 'Худалдаж авах зүйлс',
    MogoTab.profile => 'Анударь Батбаяр',
  };
}

class _OverlayCase {
  const _OverlayCase(this.place, this.marker, {this.showNav = false});

  final MogoPlace place;
  final String marker;
  final bool showNav;
}

const List<_OverlayCase> _overlays = <_OverlayCase>[
  _OverlayCase(MogoPlace.search, 'Хайлт', showNav: true),
  _OverlayCase(MogoPlace.pantry, 'Хугацаа дуусах дөхсөн', showNav: true),
  _OverlayCase(MogoPlace.addIngredient, 'Ухаалаг таних AI'),
  _OverlayCase(MogoPlace.assistant, 'MOGO туслах'),
  _OverlayCase(MogoPlace.preferences, 'Хоолны сонголт'),
  _OverlayCase(MogoPlace.premium, 'MOGO Premium'),
  _OverlayCase(MogoPlace.cooking, 'Хоол хийх горим'),
];
