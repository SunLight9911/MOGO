import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/features/catalog/mogo_demo.dart';
import 'package:mogo/shared/widgets/chrome/mogo_chrome.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('onboarding next, then skip, lands on the home shell', (
    tester,
  ) async {
    await pumpApp(tester, skipOnboarding: false);

    expect(
      find.text('Хоол хийхийг илүү хялбар, баяр баясгалантай болгоё.'),
      findsOneWidget,
    );
    expect(find.text('Орцын зохицол'), findsOneWidget);
    expect(find.text(MogoCopy.homeGreeting), findsNothing);

    await reveal(tester, find.text('Эхлэх (Дараах)'));
    await tester.tap(find.text('Эхлэх (Дараах)'));
    await tester.pumpAndSettle();

    expect(
      find.text('Гэрт байгаа орцоо бүртгэж, хоолны шинэ санаа олоорой.'),
      findsOneWidget,
    );
    expect(find.text('Орцын зохицол'), findsNothing);

    await tester.tap(find.text('Алгасах'));
    await tester.pumpAndSettle();

    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(find.text('Алгасах'), findsNothing);
    expectNoExceptions(tester, reason: 'onboarding skip');
  });

  testWidgets('onboarding can be finished from the last slide', (tester) async {
    await pumpApp(tester, skipOnboarding: false);

    const headlines = <String>[
      'Хоол хийхийг илүү хялбар, баяр баясгалантай болгоё.',
      'Гэрт байгаа орцоо бүртгэж, хоолны шинэ санаа олоорой.',
      '7 хоногийн амттай, эрүүл цэсээ төлөвлөөрэй.',
      'AI тогоочоос хүссэн үедээ зөвлөгөө аваарай.',
    ];

    for (var i = 0; i < headlines.length - 1; i++) {
      expect(find.text(headlines[i]), findsOneWidget);
      await reveal(tester, find.text('Эхлэх (Дараах)'));
      await tester.tap(find.text('Эхлэх (Дараах)'));
      await tester.pumpAndSettle();
    }

    expect(find.text(headlines.last), findsOneWidget);
    await reveal(tester, find.text('Эхлэх'));
    expect(find.text('Эхлэх'), findsWidgets);
    await tester.tap(find.text('Эхлэх'));
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
  });

  testWidgets('sign-in link on onboarding opens the shell', (tester) async {
    await pumpApp(tester, skipOnboarding: false);
    await reveal(tester, find.textContaining('Нэвтрэх'));
    await tester.tap(find.textContaining('Нэвтрэх'));
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
  });

  testWidgets('grocery check, uncheck, clear, and complete the list', (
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
    expect(decorationOf(tester, 'Сонгино'), TextDecoration.lineThrough);
    expect(decorationOf(tester, 'Сармис'), isNot(TextDecoration.lineThrough));

    await toggleGroceryItem(tester, 'Сонгино');
    expect(decorationOf(tester, 'Сонгино'), isNot(TextDecoration.lineThrough));
    await reveal(
      tester,
      find.text('${checked - 1} / $total бүтээгдэхүүн цуглуулсан'),
    );
    expect(
      find.text('${checked - 1} / $total бүтээгдэхүүн цуглуулсан'),
      findsOneWidget,
    );

    await toggleGroceryItem(tester, 'Сармис');
    expect(decorationOf(tester, 'Сармис'), TextDecoration.lineThrough);
    await reveal(
      tester,
      find.text('$checked / $total бүтээгдэхүүн цуглуулсан'),
    );
    expect(
      find.text('$checked / $total бүтээгдэхүүн цуглуулсан'),
      findsOneWidget,
    );

    await reveal(tester, find.text('Дууссаныг арилгах'));
    await tester.tap(find.text('Дууссаныг арилгах'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('0 / $total бүтээгдэхүүн цуглуулсан'));
    expect(find.text('0 / $total бүтээгдэхүүн цуглуулсан'), findsOneWidget);
    expect(find.text('Жагсаалт дууслаа.'), findsNothing);

    for (final item in MogoDemo.grocery) {
      await toggleGroceryItem(tester, item.name);
    }
    await reveal(tester, find.text('$total / $total бүтээгдэхүүн цуглуулсан'));
    expect(
      find.text('$total / $total бүтээгдэхүүн цуглуулсан'),
      findsOneWidget,
    );
    expect(find.text('Жагсаалт дууслаа.'), findsOneWidget);
    expectNoExceptions(tester, reason: 'grocery');
  });

  testWidgets('meal plan changes the day, adds a snack, and opens grocery', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.plan.navKey));
    await tester.pumpAndSettle();

    expect(find.text('Лхагва гараг · 1-р сарын 24'), findsOneWidget);
    expect(find.text('Өглөөний цай · 08:00'), findsOneWidget);

    await tester.tap(find.text('26'));
    await tester.pumpAndSettle();
    expect(find.text('Лхагва гараг · 1-р сарын 26'), findsOneWidget);
    expect(find.text('Лхагва гараг · 1-р сарын 24'), findsNothing);
    expect(find.text('Өдрийн хоол · 13:00'), findsOneWidget);

    await reveal(tester, find.text('+ Зууш эсвэл амттан нэмэх'));
    await tester.tap(find.text('+ Зууш эсвэл амттан нэмэх'));
    await tester.pump();
    expect(find.text('Зууш нэмэх сонголт нээгдлээ.'), findsOneWidget);

    await reveal(tester, find.text('Худалдаж авах жагсаалт гаргах'));
    await tester.tap(find.text('Худалдаж авах жагсаалт гаргах'));
    await tester.pumpAndSettle();
    expect(find.text('Худалдаж авах зүйлс'), findsOneWidget);
    expect(find.text('Миний төлөвлөгөө'), findsNothing);

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.tabIndex, MogoTabIndex.grocery);
    expect(router.stack, isEmpty);
  });

  testWidgets('a planned meal opens that recipe and hits the ListTile error', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.plan.navKey));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Өглөөний цай · 08:00'));
    final errors = await captureFlutterErrors(tester, () async {
      await tester.tap(find.text('Өглөөний цай · 08:00'));
      await tester.pumpAndSettle();
    });
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.recipeId, 'avocado');
    expect(router.stack.single.place, MogoPlace.recipe);
    expect(find.text(MogoDemo.byId('avocado').title), findsWidgets);
    expect(
      errors.where(
        (error) => error.contains('ListTile') && error.contains('ColoredBox'),
      ),
      isNotEmpty,
    );
  });

  testWidgets('preferences toggles, allergy chips, portions, and save', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Хоолны сонголт & хориглох орц'));
    await tester.tap(find.text('Хоолны сонголт & хориглох орц'));
    await tester.pumpAndSettle();

    expect(find.text('Дуртай гал тогоо · 2 сонгосон'), findsOneWidget);
    await reveal(tester, find.text('Ази'));
    await tester.tap(find.text('Ази'));
    await tester.pumpAndSettle();
    expect(find.text('Дуртай гал тогоо · 3 сонгосон'), findsOneWidget);

    await tester.tap(find.text('Ази'));
    await tester.pumpAndSettle();
    expect(find.text('Дуртай гал тогоо · 2 сонгосон'), findsOneWidget);

    final keto = find.widgetWithText(FilterChip, 'Кето');
    await reveal(tester, keto);
    expect(tester.widget<FilterChip>(keto).selected, isFalse);
    await tester.tap(keto);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(keto).selected, isTrue);

    final balanced = find.widgetWithText(FilterChip, 'Тэнцвэртэй эрүүл хоол');
    await reveal(tester, balanced);
    expect(tester.widget<FilterChip>(balanced).selected, isTrue);
    await tester.tap(balanced);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(balanced).selected, isFalse);

    await reveal(tester, find.widgetWithText(InputChip, 'Самар'));
    expect(find.widgetWithText(InputChip, 'Самар'), findsOneWidget);
    await reveal(tester, find.byTooltip('Нэмэх'));
    await tester.tap(find.byTooltip('Нэмэх'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Самар'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.byTooltip('Нэмэх'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, '   '), findsNothing);

    await tester.enterText(find.byType(TextField), 'Лууван');
    await tester.tap(find.byTooltip('Нэмэх'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Лууван'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(InputChip, 'Самар'),
        matching: find.byType(Icon),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'Самар'), findsNothing);
    expect(find.widgetWithText(InputChip, 'Лууван'), findsOneWidget);

    await reveal(tester, find.text('15–20 мин'));
    await reveal(tester, find.text('60+ мин'));
    expect(cardColor(tester, '15–20 мин'), isNot(cardColor(tester, '60+ мин')));
    final selected = cardColor(tester, '15–20 мин');
    final idle = cardColor(tester, '60+ мин');
    await reveal(tester, find.text('60+ мин'));
    await tester.tap(find.text('60+ мин'));
    await tester.pumpAndSettle();
    expect(cardColor(tester, '60+ мин'), selected);
    expect(cardColor(tester, '15–20 мин'), idle);

    await reveal(tester, find.text('Порцын үндсэн хэмжээ'));
    expect(find.text('2 хүн'), findsOneWidget);
    await tester.tap(portionButton(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('3 хүн'), findsOneWidget);
    await tester.tap(portionButton(Icons.remove_rounded));
    await tester.pumpAndSettle();
    await tester.tap(portionButton(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(find.text('1 хүн'), findsOneWidget);
    await tester.tap(portionButton(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(find.text('1 хүн'), findsOneWidget);

    for (var people = 1; people < 10; people++) {
      await tester.tap(portionButton(Icons.add_rounded));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('10 хүн'), findsOneWidget);
    await tester.tap(portionButton(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('10 хүн'), findsOneWidget);

    await reveal(tester, find.text('Сонголтыг хадгалах'));
    await tester.tap(find.text('Сонголтыг хадгалах'));
    await tester.pump();
    expect(find.text('Хоолны сонголт хадгалагдлаа.'), findsOneWidget);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Анударь Батбаяр'));
    expect(find.text('Анударь Батбаяр'), findsOneWidget);
    expect(find.text('Хооллолтын дэглэм'), findsNothing);

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.stack, isEmpty);
    expect(router.tabIndex, MogoTabIndex.profile);
  });

  testWidgets('profile links switch tabs and open pantry', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Миний дуртай жорууд'));
    await tester.tap(find.text('Миний дуртай жорууд'));
    await tester.pumpAndSettle();
    expect(find.text('Миний дуртай'), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Долоо хоногийн хоолны төлөвлөгөө'));
    await tester.tap(find.text('Долоо хоногийн хоолны төлөвлөгөө'));
    await tester.pumpAndSettle();
    expect(find.text('Миний төлөвлөгөө'), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Худалдан авах жагсаалт'));
    await tester.tap(find.text('Худалдан авах жагсаалт'));
    await tester.pumpAndSettle();
    expect(find.text('Худалдаж авах зүйлс'), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Миний гал тогооны нөөц'));
    await tester.tap(find.text('Миний гал тогооны нөөц'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Хугацаа дуусах дөхсөн'));
    expect(find.text('Хугацаа дуусах дөхсөн'), findsOneWidget);
    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.stack.single.place, MogoPlace.pantry);
    expect(router.stack.single.showNav, isTrue);
    expect(router.showAssistantButton, isTrue);
  });

  testWidgets('add ingredient updates the draft and returns to the pantry', (
    tester,
  ) async {
    await pumpApp(tester);
    await reveal(tester, find.text('Миний гал тогоо'));
    await tester.tap(find.text('Миний гал тогоо'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Хугацаа дуусах дөхсөн'));
    expect(find.text('Хугацаа дуусах дөхсөн'), findsOneWidget);

    await reveal(tester, find.text('Орц шинээр нэмэх'));
    await tester.tap(find.text('Орц шинээр нэмэх'));
    await tester.pumpAndSettle();
    expect(find.text('500'), findsOneWidget);

    await tester.tap(amountButton('500', Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('550'), findsOneWidget);
    await tester.tap(amountButton('550', Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(find.text('500'), findsOneWidget);

    final veggies = find.widgetWithText(ChoiceChip, 'Ногоо, жимс');
    expect(tester.widget<ChoiceChip>(veggies).selected, isFalse);
    await reveal(tester, veggies);
    await tester.tap(veggies);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(veggies).selected, isTrue);

    await reveal(tester, find.widgetWithText(ActionChip, 'Сүү'));
    await tester.tap(find.widgetWithText(ActionChip, 'Сүү'));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Гал тогоонд нэмэх'));
    await tester.tap(find.text('Гал тогоонд нэмэх'));
    await tester.pump();
    expect(find.text('Сүү · 500 г · Хөргөгч нэмэгдлээ.'), findsOneWidget);
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Хугацаа дуусах дөхсөн'));
    expect(find.text('Хугацаа дуусах дөхсөн'), findsOneWidget);
    expect(find.text('Ухаалаг таних AI'), findsNothing);

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.stack.single.place, MogoPlace.pantry);
    expect(unexpectedErrors(tester), isEmpty);
  });

  testWidgets('premium plan selection changes the trial toast', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('MOGO Premium'));
    await tester.tap(find.text('MOGO Premium'));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Жилийн эрх'));
    expect(find.text('Жилийн эрх'), findsOneWidget);
    await reveal(
      tester,
      find.widgetWithText(MogoWideButton, '7 хоног үнэгүй турших'),
    );
    await tester.tap(
      find.widgetWithText(MogoWideButton, '7 хоног үнэгүй турших'),
    );
    await tester.pump();
    expect(
      find.text('Жилийн эрхээр 7 хоногийн туршилт эхэллээ.'),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(checkedPlan('Жилийн эрх'), findsOneWidget);
    expect(checkedPlan('Сарын эрх'), findsNothing);

    await reveal(tester, find.text('Сарын эрх'));
    await tester.tap(find.text('Сарын эрх'));
    await tester.pumpAndSettle();
    expect(checkedPlan('Сарын эрх'), findsOneWidget);
    expect(checkedPlan('Жилийн эрх'), findsNothing);

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.stack.single.place, MogoPlace.premium);
  });

  testWidgets('assistant opens cooking and system back returns step by step', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('MOGO AI'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Алхамт горим'));
    expect(find.text('Алхамт горим'), findsOneWidget);

    await reveal(tester, find.text('Алхамт горим'));
    await tester.tap(find.text('Алхамт горим'));
    await tester.pumpAndSettle();
    expect(find.text('Хоол хийх горим'), findsOneWidget);
    expect(find.text('02:00'), findsOneWidget);
    expect(find.textContaining('АЛХАМ'), findsOneWidget);

    final before = tester.widget<Text>(find.textContaining('АЛХАМ')).data;
    await reveal(tester, find.textContaining('Дараагийн алхам'));
    await tester.tap(find.textContaining('Дараагийн алхам'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.textContaining('АЛХАМ')).data,
      isNot(before),
    );

    await tester.tap(find.byTooltip('Өмнөх'));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.textContaining('АЛХАМ')).data, before);

    await tester.tap(find.text('Эхлүүлэх'));
    await tester.pump();
    expect(find.text('Зогсоох'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('01:59'), findsOneWidget);
    await tester.tap(find.text('Зогсоох'));
    await tester.pump();
    expect(find.text('Эхлүүлэх'), findsOneWidget);

    await tester.tap(find.byTooltip('Дахин тохируулах'));
    await tester.pump();
    expect(find.text('02:00'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('02:00'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Алхамт горим'));
    expect(find.text('Алхамт горим'), findsOneWidget);
    expect(find.text('Хоол хийх горим'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(find.text('Алхамт горим'), findsNothing);
    expectNoExceptions(tester, reason: 'assistant cooking back');
  });

  testWidgets('the top-bar search button opens search above the tab', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Хайх'));
    await tester.pumpAndSettle();
    expect(find.text('Хурдан шүүлтүүр'), findsOneWidget);
    expect(find.text('Хайлтын илэрц (3 жор)'), findsOneWidget);

    final router = MogoScope.of(tester.element(find.byType(MogoShell)));
    expect(router.stack.single.place, MogoPlace.search);
    expect(router.showNav, isTrue);

    await tester.tap(find.byTooltip('Буцах'));
    await tester.pumpAndSettle();
    expect(find.text('Хурдан шүүлтүүр'), findsNothing);
    expect(router.stack, isEmpty);
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
  });
}

TextDecoration? decorationOf(WidgetTester tester, String name) {
  return tester.widget<Text>(find.text(name)).style?.decoration;
}

Color cardColor(WidgetTester tester, String title) {
  final card = tester.widget<MogoSoftCard>(
    find
        .ancestor(of: find.text(title), matching: find.byType(MogoSoftCard))
        .first,
  );
  return card.color;
}

Future<void> toggleGroceryItem(WidgetTester tester, String name) async {
  final tile = find.widgetWithText(CheckboxListTile, name);
  await reveal(tester, tile);
  await tester.tap(find.descendant(of: tile, matching: find.byType(Checkbox)));
  await tester.pumpAndSettle();
}

Finder checkedPlan(String title) {
  final card = find
      .ancestor(of: find.text(title), matching: find.byType(MogoSoftCard))
      .first;
  return find.descendant(
    of: card,
    matching: find.byIcon(Icons.radio_button_checked_rounded),
  );
}

Finder portionButton(IconData icon) {
  final row = find
      .ancestor(
        of: find.text('Порцын үндсэн хэмжээ'),
        matching: find.byType(Row),
      )
      .first;
  return find.descendant(of: row, matching: find.byIcon(icon));
}

Finder amountButton(String amount, IconData icon) {
  final row = find
      .ancestor(of: find.text(amount), matching: find.byType(Row))
      .first;
  return find.descendant(of: row, matching: find.byIcon(icon));
}
