import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/navigation/mogo_router.dart';

import '../support/pump_app.dart';

void main() {
  late MogoRouter router;
  late int notifications;

  setUp(() {
    router = MogoRouter();
    notifications = 0;
    router.addListener(() => notifications++);
  });

  tearDown(() => router.dispose());

  test('starts on home with the pasta recipe and an empty stack', () {
    expect(router.tabIndex, MogoTabIndex.home);
    expect(router.recipeId, 'pasta');
    expect(router.stack, isEmpty);
    expect(router.showNav, isTrue);
    expect(router.showAssistantButton, isTrue);
    expect(notifications, 0);
  });

  test('selectTab on the current tab with an empty stack does not notify', () {
    router.selectTab(MogoTabIndex.home);
    expect(router.tabIndex, MogoTabIndex.home);
    expect(router.stack, isEmpty);
    expect(notifications, 0);
  });

  test('selectTab changes the tab, clears the stack, and keeps recipeId', () {
    router.open(MogoPlace.search, showNav: true, recipeId: 'buuz');
    notifications = 0;

    router.selectTab(MogoTabIndex.grocery);

    expect(router.tabIndex, MogoTabIndex.grocery);
    expect(router.stack, isEmpty);
    expect(router.recipeId, 'buuz');
    expect(notifications, 1);
    expect(router.showNav, isTrue);
    expect(router.showAssistantButton, isFalse);
  });

  test('selectTab on the same index still clears a non-empty stack', () {
    router.open(MogoPlace.premium);
    notifications = 0;

    router.selectTab(MogoTabIndex.home);

    expect(router.tabIndex, MogoTabIndex.home);
    expect(router.stack, isEmpty);
    expect(notifications, 1);
    expect(router.showAssistantButton, isTrue);
  });

  test('showAssistantButton follows the tab only while the stack is empty', () {
    const expected = <int, bool>{
      MogoTabIndex.home: true,
      MogoTabIndex.discover: true,
      MogoTabIndex.plan: false,
      MogoTabIndex.grocery: false,
      MogoTabIndex.profile: true,
    };

    for (final entry in expected.entries) {
      router.selectTab(entry.key);
      expect(router.stack, isEmpty);
      expect(router.showNav, isTrue, reason: 'tab ${entry.key}');
      expect(
        router.showAssistantButton,
        entry.value,
        reason: 'tab ${entry.key}',
      );
    }
  });

  test('open pushes a layer, and a null recipeId leaves the previous id', () {
    String? seenId;
    router.addListener(() => seenId = router.recipeId);

    router.open(MogoPlace.recipe, recipeId: 'salmon');

    expect(router.stack, hasLength(1));
    expect(router.stack.single.place, MogoPlace.recipe);
    expect(router.stack.single.showNav, isFalse);
    expect(router.recipeId, 'salmon');
    expect(seenId, 'salmon');
    expect(notifications, 1);

    router.open(MogoPlace.cooking);
    expect(router.recipeId, 'salmon');
    expect(router.stack, hasLength(2));
    expect(router.stack.last.place, MogoPlace.cooking);
    expect(router.showNav, isFalse);
    expect(router.showAssistantButton, isFalse);
  });

  test('open replaces recipeId when a new id is provided', () {
    router.open(MogoPlace.recipe, recipeId: 'pasta');
    router.open(MogoPlace.search, showNav: true, recipeId: 'buuz');

    expect(router.recipeId, 'buuz');
    expect(router.stack, hasLength(2));
    expect(router.stack.last.showNav, isTrue);
  });

  test(
    'showNav and showAssistantButton follow the top layer for every place',
    () {
      for (final tab in <int>[
        MogoTabIndex.home,
        MogoTabIndex.discover,
        MogoTabIndex.plan,
        MogoTabIndex.grocery,
        MogoTabIndex.profile,
      ]) {
        router.selectTab(tab);
        for (final place in MogoPlace.values) {
          for (final showNav in const <bool>[false, true]) {
            router.open(place, showNav: showNav);
            expect(
              router.showNav,
              showNav,
              reason: 'tab $tab $place showNav=$showNav',
            );
            expect(
              router.showAssistantButton,
              place == MogoPlace.pantry,
              reason: 'tab $tab $place',
            );
            router.pop();
            expect(router.stack, isEmpty);
            expect(router.showNav, isTrue);
          }
        }
      }
    },
  );

  test('a covered pantry layer does not keep the assistant button', () {
    router.selectTab(MogoTabIndex.plan);
    router.open(MogoPlace.pantry, showNav: true);
    expect(router.showAssistantButton, isTrue);
    expect(router.showNav, isTrue);

    router.open(MogoPlace.addIngredient);
    expect(router.showAssistantButton, isFalse);
    expect(router.showNav, isFalse);

    router.pop();
    expect(router.stack.single.place, MogoPlace.pantry);
    expect(router.showAssistantButton, isTrue);
    expect(router.showNav, isTrue);
  });

  test('pop removes the top layer and ignores an empty stack', () {
    router.pop();
    expect(notifications, 0);
    expect(router.stack, isEmpty);

    router.open(MogoPlace.search, showNav: true);
    router.open(MogoPlace.preferences);
    notifications = 0;

    router.pop();
    expect(router.stack.single.place, MogoPlace.search);
    expect(router.showNav, isTrue);
    expect(notifications, 1);

    router.pop();
    expect(router.stack, isEmpty);
    expect(router.showNav, isTrue);
    expect(notifications, 2);

    router.pop();
    expect(router.stack, isEmpty);
    expect(notifications, 2);
  });

  testWidgets('MogoScope.of returns the hosted router', (tester) async {
    final hosted = MogoRouter();
    addTearDown(hosted.dispose);
    late MogoRouter found;

    await tester.pumpWidget(
      MogoScope(
        router: hosted,
        child: Builder(
          builder: (context) {
            found = MogoScope.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(found, same(hosted));
    expect(drainExceptions(tester), isEmpty);
  });

  testWidgets('MogoScope.of asserts when the scope is missing', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _MissingScopeProbe()));

    final message = drainExceptions(tester).map((error) => '$error').join('\n');
    expect(message, contains('MogoScope is missing'));
  });
}

class _MissingScopeProbe extends StatelessWidget {
  const _MissingScopeProbe();

  @override
  Widget build(BuildContext context) {
    MogoScope.of(context);
    return const SizedBox.shrink();
  }
}
