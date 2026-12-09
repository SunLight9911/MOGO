import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/theme/theme/mogo_theme.dart';
import 'package:mogo/shared/widgets/buttons/mogo_button.dart';
import 'package:mogo/shared/widgets/cards/mogo_daily_meal_card.dart';
import 'package:mogo/shared/widgets/cards/mogo_premium_card.dart';
import 'package:mogo/shared/widgets/cards/mogo_recipe_card.dart';
import 'package:mogo/shared/widgets/chips/mogo_filter_chip.dart';
import 'package:mogo/shared/widgets/chips/mogo_mood_chip.dart';
import 'package:mogo/shared/widgets/feedback/mogo_error_state.dart';
import 'package:mogo/shared/widgets/feedback/mogo_loading_skeleton.dart';
import 'package:mogo/shared/widgets/feedback/mogo_snackbar.dart';
import 'package:mogo/shared/widgets/inputs/mogo_search_field.dart';
import 'package:mogo/shared/widgets/inputs/mogo_text_field.dart';

void main() {
  Widget harness(Widget child) {
    return MaterialApp(
      theme: MogoTheme.light,
      home: Scaffold(body: Center(child: child)),
    );
  }

  Size buttonSize(WidgetTester tester) {
    return tester.getSize(
      find.descendant(
        of: find.byType(MogoPrimaryButton),
        matching: find.byType(AnimatedContainer),
      ),
    );
  }

  testWidgets('primary button fires once and ignores a disabled tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      harness(MogoPrimaryButton(label: 'Хадгалах', onPressed: () => taps++)),
    );
    await tester.tap(find.text('Хадгалах'));
    await tester.pump();
    expect(taps, 1);

    await tester.pumpWidget(
      harness(const MogoPrimaryButton(label: 'Хадгалах')),
    );
    await tester.tap(find.text('Хадгалах'), warnIfMissed: false);
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('loading keeps the primary button size and blocks taps', (
    tester,
  ) async {
    var taps = 0;
    const label = 'Хадгалах';

    await tester.pumpWidget(
      harness(MogoPrimaryButton(label: label, onPressed: () => taps++)),
    );
    final idle = buttonSize(tester);

    await tester.pumpWidget(
      harness(
        MogoPrimaryButton(
          label: label,
          isLoading: true,
          onPressed: () => taps++,
        ),
      ),
    );
    expect(buttonSize(tester), idle);

    await tester.tap(find.byType(MogoPrimaryButton));
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('filter and mood chips report selection', (tester) async {
    var filter = false;
    var mood = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: MogoTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  MogoFilterChip(
                    label: 'Хурдан',
                    selected: filter,
                    onSelected: (value) => setState(() => filter = value),
                  ),
                  MogoMoodChip(
                    label: 'Эрүүл',
                    icon: Icons.spa_rounded,
                    selected: mood,
                    onSelected: (value) => setState(() => mood = value),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Хурдан'));
    await tester.tap(find.text('Эрүүл'));
    await tester.pump();
    expect(filter, isTrue);
    expect(mood, isTrue);
  });

  testWidgets('text field shows a separate error and search can clear', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? latest;

    await tester.pumpWidget(
      MaterialApp(
        theme: MogoTheme.light,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const MogoTextField(label: 'Нэр', error: 'Нэрээ оруулна уу'),
              MogoSearchField(
                controller: controller,
                onChanged: (value) => latest = value,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Нэр'), findsOneWidget);
    expect(find.text('Нэрээ оруулна уу'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'банш');
    await tester.pump();
    expect(controller.text, 'банш');
    expect(latest, 'банш');

    await tester.tap(find.byTooltip(MogoCopy.clear));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(latest, isEmpty);
  });

  testWidgets('error state retry and snackbar are explicit', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: MogoTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Column(
                children: [
                  Expanded(
                    child: MogoErrorState(
                      title: 'Ачаалсангүй',
                      message: 'Холболтоо шалгаад дахин оролдоно уу.',
                      onRetry: () => retries++,
                    ),
                  ),
                  MogoPrimaryButton(
                    label: 'Мэдэгдэл',
                    onPressed: () {
                      MogoSnackbar.show(
                        context,
                        message: 'Амжилттай хадгаллаа',
                        kind: MogoSnackbarKind.success,
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text(MogoCopy.retry));
    await tester.pump();
    expect(retries, 1);

    await tester.tap(find.text('Мэдэгдэл'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Амжилттай хадгаллаа'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.pump(MogoSnackbar.duration);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('recipe, daily, and premium foundations lay out', (tester) async {
    var cardTaps = 0;
    var favoriteTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: MogoTheme.light,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                MogoRecipeCard(
                  title: 'Өндөгтэй талх',
                  timeLabel: '15 мин',
                  servingsLabel: '2 хүн',
                  costLabel: '12 мянга',
                  onTap: () => cardTaps++,
                  onFavoriteToggle: () => favoriteTaps++,
                ),
                MogoDailyMealCard(
                  title: 'Ногоотой хуурга',
                  recommendation: 'Өнөөдрийн санал',
                  meta: '30 мин · 4 хүн',
                  primaryActionLabel: 'Хоолоо хийх',
                  secondaryActionLabel: 'Өөр хоол',
                  onPrimary: () {},
                  onSecondary: () {},
                ),
                const MogoPremiumCard(
                  title: 'Өдөр бүр амар',
                  description: 'Төлөвлөгөө, жагсаалт нэг дор.',
                  actionLabel: 'Дэлгэрэнгүй',
                ),
                const MogoLoadingSkeleton(height: 24),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Өндөгтэй талх'), findsOneWidget);
    expect(find.text('Ногоотой хуурга'), findsOneWidget);
    expect(find.text(MogoCopy.premiumBadge), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip(MogoCopy.addFavorite));
    await tester.pump();
    expect(favoriteTaps, 1);
    expect(cardTaps, 0);

    await tester.ensureVisible(find.text('Өндөгтэй талх'));
    await tester.tap(find.text('Өндөгтэй талх'));
    await tester.pump();
    expect(cardTaps, 1);
  });
}
