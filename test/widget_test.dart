import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/theme/colors/mogo_colors.dart';
import 'package:mogo/core/theme/typography/mogo_typography.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> useSize(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets('home uses MOGO theme and Mongolian copy', (tester) async {
    await useSize(tester, const Size(390, 844));
    await tester.pumpWidget(const MogoApp(skipOnboarding: true));
    await tester.pumpAndSettle();

    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(find.text(MogoCopy.homeQuestion), findsOneWidget);
    expect(MogoCopy.homeQuestion.contains('Ө'), isTrue);
    expect(MogoCopy.homeQuestion.contains('ө'), isTrue);
    expect(MogoCopy.groceryTitle.contains('ү'), isTrue);

    final theme = Theme.of(tester.element(find.text(MogoCopy.homeGreeting)));
    expect(theme.scaffoldBackgroundColor, MogoColors.cream);
    expect(theme.colorScheme.primary, MogoColors.coral);
    expect(theme.colorScheme.onPrimary, MogoColors.white);
    expect(
      theme.textTheme.headlineLarge?.fontFamily,
      MogoTypography.fontFamily,
    );
    expect(theme.textTheme.headlineLarge?.fontSize, 26);
    expect(theme.textTheme.bodyMedium?.fontSize, 14);

    final greeting = tester.widget<Text>(find.text(MogoCopy.homeGreeting));
    expect(greeting.style?.fontFamily, MogoTypography.fontFamily);
    expect(greeting.style?.fontWeight, FontWeight.w800);
  });

  testWidgets('navigation switches tabs and restores home', (tester) async {
    await useSize(tester, const Size(390, 844));
    await tester.pumpWidget(const MogoApp(skipOnboarding: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(MogoTab.grocery.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Худалдаж авах зүйлс'), findsOneWidget);
    expect(find.text(MogoCopy.homeGreeting), findsNothing);

    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Миний дуртай'), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.plan.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Миний төлөвлөгөө'), findsOneWidget);

    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Профайл засах'), findsOneWidget);
    expect(find.text('Анударь Батбаяр'), findsNothing);

    await tester.tap(find.byKey(MogoTab.home.navKey));
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.homeGreeting), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shell fits a compact phone without overflow', (tester) async {
    await useSize(tester, const Size(320, 640));
    await tester.pumpWidget(const MogoApp(skipOnboarding: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final tab in MogoTab.values) {
      await tester.tap(find.byKey(tab.navKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('larger text does not overflow the shell', (tester) async {
    await useSize(tester, const Size(360, 780));
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(const MogoApp(skipOnboarding: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(MogoTab.discover.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Миний дуртай'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
