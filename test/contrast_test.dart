import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/theme/colors/mogo_palette.dart';
import 'package:mogo/features/catalog/mogo_recipe_catalog.dart';
import 'package:mogo/features/onboarding/presentation/onboarding_screen.dart';
import 'package:mogo/features/pantry/presentation/pantry_screen.dart';
import 'package:mogo/features/preferences/presentation/preferences_screen.dart';
import 'package:mogo/features/premium/presentation/premium_screen.dart';
import 'package:mogo/features/recipe/presentation/recipe_detail_screen.dart';

double _linear(double channel) {
  return channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double mogoContrastRatio(Color foreground, Color background) {
  final fg =
      0.2126 * _linear(foreground.r) +
      0.7152 * _linear(foreground.g) +
      0.0722 * _linear(foreground.b);
  final bg =
      0.2126 * _linear(background.r) +
      0.7152 * _linear(background.g) +
      0.0722 * _linear(background.b);
  final lighter = math.max(fg, bg);
  final darker = math.min(fg, bg);
  return (lighter + 0.05) / (darker + 0.05);
}

void _expectPair(String name, Color foreground, Color background) {
  expect(
    mogoContrastRatio(foreground, background),
    greaterThanOrEqualTo(4.5),
    reason: name,
  );
}

void _expectPalette(MogoPalette palette, String theme) {
  _expectPair('$theme text/background', palette.text, palette.background);
  _expectPair('$theme text/card', palette.text, palette.card);
  _expectPair(
    '$theme secondary/background',
    palette.textSecondary,
    palette.background,
  );
  _expectPair('$theme secondary/card', palette.textSecondary, palette.card);
  _expectPair('$theme muted/background', palette.textMuted, palette.background);
  _expectPair('$theme muted/card', palette.textMuted, palette.card);
  _expectPair('$theme coral/background', palette.coral, palette.background);
  _expectPair('$theme coral/card', palette.coral, palette.card);
  _expectPair('$theme coral/coralSoft', palette.coral, palette.coralSoft);
  _expectPair('$theme sage/background', palette.sage, palette.background);
  _expectPair('$theme sage/card', palette.sage, palette.card);
  _expectPair('$theme sage/mint', palette.sage, palette.mint);
  _expectPair('$theme onAccent/coral', palette.onAccent, palette.coral);
  _expectPair('$theme text/oat', palette.text, palette.oat);
  _expectPair('$theme text/sand', palette.text, palette.sand);
}

Color? _textColor(WidgetTester tester, String text) {
  final widget = tester.widget<Text>(find.text(text).first);
  return widget.style?.color ??
      DefaultTextStyle.of(tester.element(find.text(text).first)).style.color;
}

void main() {
  final recipes = MogoRecipeCatalog.parse(
    File('content/recipes/recipes.json').readAsStringSync(),
  );

  test('light and dark palette pairs meet 4.5:1', () {
    _expectPalette(MogoPalette.light, 'light');
    _expectPalette(MogoPalette.dark, 'dark');
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    required Brightness brightness,
    bool skipOnboarding = true,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: skipOnboarding,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final brightness in <Brightness>[Brightness.light, Brightness.dark]) {
    testWidgets('key screens keep readable copy in $brightness', (
      tester,
    ) async {
      await pumpApp(
        tester,
        brightness: brightness,
        skipOnboarding: brightness == Brightness.light ? false : true,
      );
      final palette = brightness == Brightness.dark
          ? MogoPalette.dark
          : MogoPalette.light;

      if (brightness == Brightness.light) {
        expect(find.byType(OnboardingScreen), findsOneWidget);
        final body = _textColor(
          tester,
          'Өнөөдөр юу хийх вэ гэж толгойгоо гашилгах хэрэггүй. MOGO таны гал тогоог ухаалгаар чиглүүлнэ.',
        );
        expect(body, isNotNull);
        _expectPair('onboarding body', body!, palette.background);
        await tester.tap(find.text('Алгасах'));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(MogoTab.plan.navKey));
      await tester.pumpAndSettle();
      _expectPair(
        'plan eyebrow',
        _textColor(tester, '7 ХОНОГИЙН ХООЛНЫ ХУВААРЬ')!,
        palette.background,
      );
      _expectPair(
        'plan blurb',
        _textColor(tester, 'Энэ долоо хоногийн тэнцвэртэй, амттай хоолнууд.')!,
        palette.background,
      );
      _expectPair(
        'plan percent',
        _textColor(tester, '82%')!,
        Color.alphaBlend(
          palette.mint.withValues(alpha: 0.45),
          palette.background,
        ),
      );

      final router = MogoScope.of(tester.element(find.byType(MogoShell)));
      router.open(MogoPlace.pantry, showNav: true);
      await tester.pumpAndSettle();
      expect(find.byType(PantryScreen), findsOneWidget);
      _expectPair(
        'pantry blurb',
        _textColor(
          tester,
          'Гэрт байгаа орцоо бүртгээд шинэ, амтат хоолны санаагаа аваарай.',
        )!,
        palette.background,
      );
      _expectPair(
        'pantry count',
        _textColor(tester, 'бэлэн орц')!,
        palette.card,
      );

      router.open(MogoPlace.preferences);
      await tester.pumpAndSettle();
      expect(find.byType(PreferencesScreen), findsOneWidget);
      _expectPair(
        'preferences blurb',
        _textColor(
          tester,
          'Таны өдөр тутмын хоолны сонирхолд нийцүүлэн MOGO төгс жор, цэсийг санал болгоно.',
        )!,
        palette.background,
      );
      router.pop();
      await tester.pumpAndSettle();

      router.open(MogoPlace.recipe, recipeId: 'bansh');
      await tester.pumpAndSettle();
      expect(find.byType(RecipeDetailScreen), findsOneWidget);
      final bansh = recipes.firstWhere((recipe) => recipe.id == 'bansh');
      _expectPair(
        'recipe blurb',
        _textColor(tester, bansh.blurb)!,
        palette.background,
      );
      router.pop();
      await tester.pumpAndSettle();

      router.open(MogoPlace.premium);
      await tester.pumpAndSettle();
      expect(find.byType(PremiumScreen), findsOneWidget);
      _expectPair(
        'premium eyebrow',
        _textColor(tester, 'MOGO ПРЕМИУМ · ТУН УДАХГҮЙ')!,
        palette.background,
      );
      _expectPair(
        'premium blurb',
        _textColor(
          tester,
          'MOGO Премиум нь таны амт, цаг, гэрт байгаа орцод тохирсон хоолны санаа, төлөвлөгөөг санал болгох зорилготой.',
        )!,
        palette.background,
      );
    });
  }

  testWidgets('search button is at least 48 dp', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository(recipeCatalog: recipes),
      ),
    );
    await tester.pumpAndSettle();

    final size = tester.getSize(find.byTooltip('Хайх'));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('onboarding still opens home when saving seen fails', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MogoApp(repository: _FailingOnboardingSave()));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Алгасах'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('Сайн уу!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FailingOnboardingSave extends MogoMemoryRepository {
  _FailingOnboardingSave()
    : super(
        recipeCatalog: MogoRecipeCatalog.parse(
          File('content/recipes/recipes.json').readAsStringSync(),
        ),
      );

  @override
  Future<void> saveOnboardingSeen({required bool seen}) async {
    throw StateError('disk');
  }
}
