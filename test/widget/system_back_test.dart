import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';

import '../support/pump_app.dart';

void main() {
  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
  }

  testWidgets('system back pops a single overlay back to the tab', (
    tester,
  ) async {
    await pumpApp(tester);
    final router = await openPlace(
      tester,
      MogoPlace.search,
      showNav: true,
      recipeId: 'salmon',
    );
    expect(find.text('Хурдан шүүлтүүр'), findsOneWidget);
    expect(router.recipeId, 'salmon');
    expect(router.stack.single.place, MogoPlace.search);

    await systemBack(tester);

    expect(find.text('Хурдан шүүлтүүр'), findsNothing);
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(router.stack, isEmpty);
    expect(router.tabIndex, MogoTabIndex.home);
    expect(router.recipeId, 'salmon');
    expectNoExceptions(tester, reason: 'back from search');
  });

  testWidgets('system back pops only the top overlay', (tester) async {
    await pumpApp(tester);
    await openPlace(tester, MogoPlace.pantry, showNav: true);
    final router = await openPlace(tester, MogoPlace.addIngredient);
    expect(router.stack, hasLength(2));
    expect(find.text('Ухаалаг таних AI'), findsOneWidget);
    await reveal(tester, find.text('Хугацаа дуусах дөхсөн'));
    expect(find.text('Хугацаа дуусах дөхсөн'), findsOneWidget);

    await systemBack(tester);

    expect(find.text('Ухаалаг таних AI'), findsNothing);
    expect(find.text('Хугацаа дуусах дөхсөн'), findsOneWidget);
    expect(router.stack, hasLength(1));
    expect(router.stack.single.place, MogoPlace.pantry);
    expect(router.showNav, isTrue);
    expect(router.showAssistantButton, isTrue);

    await systemBack(tester);

    expect(find.text('Хугацаа дуусах дөхсөн'), findsNothing);
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(router.stack, isEmpty);
    expectNoExceptions(tester, reason: 'back through pantry');
  });

  testWidgets('system back does not change the selected tab', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    final router = await openPlace(tester, MogoPlace.assistant);
    await reveal(tester, find.text('Алхамт горим'));
    expect(find.text('Алхамт горим'), findsOneWidget);
    expect(router.tabIndex, MogoTabIndex.discover);

    await systemBack(tester);

    expect(find.text('Алхамт горим'), findsNothing);
    expect(find.text('Миний дуртай'), findsOneWidget);
    expect(router.tabIndex, MogoTabIndex.discover);
    expect(router.stack, isEmpty);
    expectNoExceptions(tester, reason: 'back to discover');
  });

  testWidgets('system back on an empty stack does not throw', (tester) async {
    await pumpApp(tester);
    expect(find.byType(MogoShell), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(drainExceptions(tester), isEmpty);
  });
}
