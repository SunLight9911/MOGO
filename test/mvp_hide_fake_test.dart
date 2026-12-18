import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> pumpShell(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MogoApp(skipOnboarding: true));
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, MogoTab tab) async {
    await tester.tap(find.byKey(tab.navKey));
    await tester.pumpAndSettle();
  }

  Finder visibleVerticalList() {
    return find.byWidgetPredicate((widget) {
      return widget is Scrollable && widget.axisDirection == AxisDirection.down;
    }).hitTestable();
  }

  /// Walks the visible vertical list so lazy children are built.
  Future<void> expectAbsent(WidgetTester tester, String text) async {
    expect(find.text(text), findsNothing);
    final scrollable = find.byWidgetPredicate((widget) {
      return widget is Scrollable && widget.axisDirection == AxisDirection.down;
    }).hitTestable();
    if (scrollable.evaluate().isEmpty) {
      return;
    }
    final position = tester.state<ScrollableState>(scrollable).position;
    while (position.pixels < position.maxScrollExtent) {
      position.jumpTo(
        (position.pixels + 400).clamp(0, position.maxScrollExtent),
      );
      await tester.pump();
      expect(find.text(text), findsNothing);
    }
  }

  testWidgets('hidden mvp surfaces stay out of the five tabs', (tester) async {
    await pumpShell(tester);

    expect(MogoTab.values, hasLength(5));
    for (final tab in MogoTab.values) {
      expect(find.byKey(tab.navKey), findsOneWidget);
    }

    expect(find.text('MOGO AI'), findsNothing);
    expect(find.text('Улаанбаатар · Нартай'), findsNothing);
    await expectAbsent(tester, '+8 найз хийсэн');

    await openTab(tester, MogoTab.discover);
    expect(find.text('Миний дуртай'), findsOneWidget);
    expect(find.text('Цуглуулга нэмэх'), findsNothing);

    await openTab(tester, MogoTab.grocery);
    expect(find.text('Худалдаж авах зүйлс'), findsOneWidget);
    expect(find.text('Дэлгүүрийн горим эхлүүлэх'), findsNothing);

    await openTab(tester, MogoTab.profile);
    expect(find.text('Профайл засах'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Хэлний сонголт'), 400);
    expect(find.text('Хэлний сонголт'), findsOneWidget);
    expect(find.text('Анударь Батбаяр'), findsNothing);
    expect(
      find.text('@anudari.b · Гэрийн тогооч · 142 жор туршсан'),
      findsNothing,
    );
    expect(find.textContaining('142 жор туршсан'), findsNothing);
    expect(find.text('Хийсэн хоол'), findsNothing);
    expect(find.text('Цуглуулга'), findsNothing);
    expect(find.text('12 өдөр дараалсан'), findsNothing);
    expect(find.text('Мэдэгдэл тохируулах'), findsNothing);
    expect(find.text('Нууцлал & аюулгүй байдал'), findsNothing);
    expect(find.text('Системээс гарах'), findsNothing);
  });

  testWidgets('recommend button opens search instead of the assistant', (
    tester,
  ) async {
    await pumpShell(tester);

    await tester.ensureVisible(find.text('Хоол санал болгох ✨'));
    await tester.tap(find.text('Хоол санал болгох ✨'));
    await tester.pumpAndSettle();

    expect(find.text('Хайлт'), findsOneWidget);
    expect(find.text('Жор, орц хайх'), findsOneWidget);
    expect(find.textContaining('Сайн байна уу, Анударь'), findsNothing);
    expect(find.text('MOGO AI'), findsNothing);
  });

  testWidgets('adding a snack says coming soon', (tester) async {
    await pumpShell(tester);

    await openTab(tester, MogoTab.plan);
    await tester.scrollUntilVisible(
      find.text('+ Зууш эсвэл амттан нэмэх'),
      300,
      scrollable: visibleVerticalList(),
    );
    await tester.tap(find.text('+ Зууш эсвэл амттан нэмэх'));
    await tester.pump();

    expect(find.text('Тун удахгүй'), findsOneWidget);
    expect(find.text('Зууш нэмэх сонголт нээгдлээ.'), findsNothing);
  });

  testWidgets('onboarding hides login and pantry add stays available', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MogoApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Эхлэх (Дараах)'),
      200,
      scrollable: visibleVerticalList(),
    );
    expect(find.text('Эхлэх (Дараах)'), findsOneWidget);
    expect(find.textContaining('Нэвтрэх'), findsNothing);

    for (var step = 0; step < 3; step++) {
      await tester.ensureVisible(find.text('Эхлэх (Дараах)'));
      await tester.tap(find.text('Эхлэх (Дараах)'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Эхлэх'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Миний гал тогоо'),
      300,
      scrollable: visibleVerticalList(),
    );
    await tester.tap(find.text('Миний гал тогоо'));
    await tester.pumpAndSettle();
    expect(find.text('УХААЛАГ ХӨРГӨГЧ'), findsOneWidget);

    final addIngredient = find.text('Орц шинээр нэмэх');
    final scrollable = visibleVerticalList();
    await tester.scrollUntilVisible(addIngredient, 300, scrollable: scrollable);
    // The 50-recipe pantry list is long, so the button can stop under the bar.
    await tester.drag(scrollable, const Offset(0, -140));
    await tester.pumpAndSettle();
    await tester.tap(addIngredient);
    await tester.pumpAndSettle();

    expect(find.text('Орцын нэр'), findsOneWidget);
    expect(find.text('Ухаалаг таних AI'), findsNothing);
  });
}
