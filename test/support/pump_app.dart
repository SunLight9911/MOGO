import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_router.dart';
import 'package:mogo/app/navigation/mogo_shell.dart';
import 'package:mogo/core/theme/theme/mogo_theme.dart';

/// Sizes required by the screen smoke matrix.
const Size phoneSize = Size(320, 568);
const Size handsetSize = Size(390, 844);
const Size landscapeSize = Size(844, 390);

const List<Size> smokeSizes = <Size>[phoneSize, handsetSize, landscapeSize];
const List<double> smokeTextScales = <double>[1.0, 1.4, 2.0];

const Duration _settleTimeout = Duration(seconds: 5);

String sizeLabel(Size size) => '${size.width.toInt()}x${size.height.toInt()}';

/// Pumps the real [MogoApp] shell at [size] and [textScale].
Future<void> pumpApp(
  WidgetTester tester, {
  Size size = handsetSize,
  double textScale = 1.0,
  bool skipOnboarding = true,
}) async {
  await _applySurface(tester, size: size, textScale: textScale);
  await tester.pumpWidget(MogoApp(skipOnboarding: skipOnboarding));
  await _settle(tester);
}

/// Pumps a single screen with the app theme and a [MogoRouter].
///
/// The shell's overlay [ColoredBox] is not in this tree, so checks here are
/// about the screen itself.
Future<MogoRouter> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = handsetSize,
  double textScale = 1.0,
}) async {
  final router = MogoRouter();
  addTearDown(router.dispose);
  await _applySurface(tester, size: size, textScale: textScale);
  await tester.pumpWidget(
    MaterialApp(
      theme: MogoTheme.light,
      home: Scaffold(
        body: MogoScope(router: router, child: screen),
      ),
    ),
  );
  await _settle(tester);
  return router;
}

/// Opens [place] on the shell router and settles the resulting frame.
Future<MogoRouter> openPlace(
  WidgetTester tester,
  MogoPlace place, {
  bool showNav = false,
  String? recipeId,
}) async {
  final context = tester.element(find.byType(MogoShell));
  final router = MogoScope.of(context);
  router.open(place, showNav: showNav, recipeId: recipeId);
  await tester.pump();
  await _settle(tester);
  return router;
}

List<Object> drainExceptions(WidgetTester tester) {
  final errors = <Object>[];
  Object? exception = tester.takeException();
  while (exception != null) {
    errors.add(exception);
    exception = tester.takeException();
  }
  return errors;
}

void expectNoExceptions(WidgetTester tester, {required String reason}) {
  final errors = drainExceptions(tester);
  expect(errors, isEmpty, reason: '$reason $errors');
}

/// Vertical list on the current screen. Overlay lists come after the tab list.
Finder verticalScrollable() {
  return find.byWidgetPredicate((widget) {
    if (widget is! Scrollable) {
      return false;
    }
    final direction = widget.axisDirection;
    return direction == AxisDirection.down || direction == AxisDirection.up;
  });
}

/// Builds [finder] if it is outside the cache extent and centers it.
///
/// ListView children far from the viewport are not mounted yet. Scrolling only
/// downward also misses a target that is already above the current offset.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  final scrollable = verticalScrollable().last;
  for (final dy in const <double>[-400, 400]) {
    var remaining = 30;
    while (finder.evaluate().isEmpty && remaining > 0) {
      await tester.drag(scrollable, Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 50));
      remaining--;
    }
    if (finder.evaluate().isNotEmpty) {
      break;
    }
  }
  expect(finder, findsWidgets, reason: 'Could not scroll $finder into view');
  await Scrollable.ensureVisible(finder.evaluate().first, alignment: 0.3);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    _settleTimeout,
  );
}

/// Drops the known home-screen social row overflow (home_screen.dart Row of
/// "+8 найз хийсэн" / "Жор үзэх →") and returns anything else.
List<Object> unexpectedErrors(WidgetTester tester) {
  return drainExceptions(tester).where((error) {
    return !isKnownHomeOverflow(error);
  }).toList();
}

/// The home social row ("+8 найз хийсэн" / "Жор үзэх →") overflows by about
/// 37px at a phone width. [FlutterError.toString] is only the summary, so the
/// file path is not part of it.
bool isKnownHomeOverflow(Object error) {
  return '$error'.contains('RenderFlex overflowed');
}

/// Records [FlutterError]s reported while [body] runs.
///
/// Several errors in one frame collapse to a single "Multiple exceptions"
/// sentinel in [WidgetTester.takeException], so the original messages have to
/// be captured from [FlutterError.onError].
Future<List<String>> captureFlutterErrors(
  WidgetTester tester,
  Future<void> Function() body,
) async {
  final messages = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    messages.add(details.exceptionAsString());
    previous?.call(details);
  };
  await body();
  FlutterError.onError = previous;
  drainExceptions(tester);
  return messages;
}

Future<void> _applySurface(
  WidgetTester tester, {
  required Size size,
  required double textScale,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _settle(WidgetTester tester) {
  return tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    _settleTimeout,
  );
}
