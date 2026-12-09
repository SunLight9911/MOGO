import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';

import '../test/support/pump_app.dart';

/// Headless journeys. Run with `flutter test integration_test` (Linux desktop
/// or the Flutter tester). These are the same flows as the widget tests, driven
/// through the real [MogoApp] widget tree.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('onboarding skip opens the home shell', (tester) async {
    await pumpApp(tester, skipOnboarding: false);
    expect(find.text('Алгасах'), findsOneWidget);
    expect(find.text(MogoCopy.homeGreeting), findsNothing);

    await tester.tap(find.text('Алгасах'));
    await tester.pumpAndSettle();

    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(find.text('Алгасах'), findsNothing);
    expectNoExceptions(tester, reason: 'integration onboarding');
  });

  testWidgets('the five tabs show their own titles', (tester) async {
    await pumpApp(tester);

    const markers = <MogoTab, String>{
      MogoTab.home: MogoCopy.homeGreeting,
      MogoTab.discover: 'Миний дуртай',
      MogoTab.plan: 'Миний төлөвлөгөө',
      MogoTab.grocery: 'Худалдаж авах зүйлс',
      MogoTab.profile: 'Анударь Батбаяр',
    };

    for (final entry in markers.entries) {
      await tester.tap(find.byKey(entry.key.navKey));
      await tester.pumpAndSettle();
      await reveal(tester, find.text(entry.value));
      expect(find.text(entry.value), findsOneWidget);
      final router = MogoScope.of(tester.element(find.byType(MogoShell)));
      expect(router.tabIndex, entry.key.index);
      expect(router.stack, isEmpty);
    }
    expectNoExceptions(tester, reason: 'integration tabs');
  });

  testWidgets(
    'opening a recipe reports the ListTile error and back closes it',
    (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(MogoTab.plan.navKey));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Өглөөний цай · 08:00'));
      final errors = await captureFlutterErrors(tester, () async {
        await tester.tap(find.text('Өглөөний цай · 08:00'));
        await tester.pumpAndSettle();
      });
      expect(
        errors.where(
          (error) => error.contains('ListTile') && error.contains('ColoredBox'),
        ),
        isNotEmpty,
      );

      final router = MogoScope.of(tester.element(find.byType(MogoShell)));
      expect(router.recipeId, 'avocado');
      expect(router.stack.single.place, MogoPlace.recipe);
      expect(find.text(MogoDemo.byId('avocado').title), findsWidgets);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.stack, isEmpty);
      await reveal(tester, find.text('Миний төлөвлөгөө'));
      expect(find.text('Миний төлөвлөгөө'), findsOneWidget);
      expectNoExceptions(tester, reason: 'integration recipe back');
    },
  );

  testWidgets('grocery check and uncheck update the progress count', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.grocery.navKey));
    await tester.pumpAndSettle();

    final total = MogoDemo.grocery.length;
    final checked = MogoDemo.grocery.where((item) => item.checked).length;
    expect(
      find.text('$checked / $total бүтээгдэхүүн цуглуулсан'),
      findsOneWidget,
    );

    final onion = find.widgetWithText(CheckboxListTile, 'Сонгино');
    await reveal(tester, onion);
    await tester.tap(
      find.descendant(of: onion, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('${checked - 1} / $total бүтээгдэхүүн цуглуулсан'),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: onion, matching: find.byType(Checkbox)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('$checked / $total бүтээгдэхүүн цуглуулсан'),
      findsOneWidget,
    );
    expectNoExceptions(tester, reason: 'integration grocery');
  });

  testWidgets(
    'search quick filter drops recipes that take 25 minutes or more',
    (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Хайх'));
      await tester.pumpAndSettle();
      expect(find.text('Хайлтын илэрц (3 жор)'), findsOneWidget);

      await reveal(tester, find.text('< 25 мин'));
      await tester.tap(find.text('< 25 мин'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('Хайлтын илэрц (1 жор)'));
      expect(find.text('Хайлтын илэрц (1 жор)'), findsOneWidget);
      await reveal(tester, find.text(MogoDemo.byId('pesto').title));
      expect(find.text(MogoDemo.byId('pesto').title), findsWidgets);
      expectNoExceptions(tester, reason: 'integration search');
    },
  );
}
