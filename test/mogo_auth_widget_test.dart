import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/app/mogo_app.dart';
import 'package:mogo/app/navigation/mogo_tab.dart';
import 'package:mogo/core/api/mogo_token_store.dart';
import 'package:mogo/core/constants/mogo_copy.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/features/auth/presentation/login_screen.dart';
import 'package:mogo/features/auth/presentation/register_screen.dart';
import 'package:mogo/features/profile/presentation/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mogo_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeMogoBackend backend;
  late MogoMemoryTokenStore tokens;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    backend = FakeMogoBackend();
    tokens = MogoMemoryTokenStore();
  });

  Future<void> pumpApiApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository.seeded(),
        apiBaseUrl: 'http://mogo.test',
        httpClient: backend.client,
        tokenStore: tokens,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(find.byKey(MogoTab.profile.navKey));
    await tester.pumpAndSettle();
  }

  Future<void> scrollProfile(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
  }

  testWidgets('local mode hides login on the profile screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(skipOnboarding: true, repository: MogoMemoryRepository.seeded()),
    );
    await tester.pumpAndSettle();
    await openProfile(tester);
    expect(find.byKey(const Key('profile-login')), findsNothing);
    expect(find.text(MogoCopy.loginTitle), findsNothing);
  });

  testWidgets('login, logout, and compact layout stay usable', (tester) async {
    await pumpApiApp(tester);
    await openProfile(tester);
    await scrollProfile(tester, find.byKey(const Key('profile-login')));
    await tester.tap(find.byKey(const Key('profile-login')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login-email')), backend.email);
    await tester.enterText(
      find.byKey(const Key('login-password')),
      backend.password,
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);

    await openProfile(tester);
    await scrollProfile(tester, find.byKey(const Key('profile-logout')));
    expect(find.text(backend.email), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-logout')));
    await tester.pumpAndSettle();
    await scrollProfile(tester, find.byKey(const Key('profile-login')));
    expect(find.byKey(const Key('profile-login')), findsOneWidget);
  });

  testWidgets('register creates a session', (tester) async {
    await pumpApiApp(tester);
    await openProfile(tester);
    await scrollProfile(tester, find.byKey(const Key('profile-login')));
    await tester.tap(find.byKey(const Key('profile-login')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('login-register')));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('register-email')),
      'shine@mogo.test',
    );
    await tester.enterText(
      find.byKey(const Key('register-password')),
      'password1',
    );
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('delete account asks for confirmation', (tester) async {
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    await pumpApiApp(tester);
    await openProfile(tester);
    await scrollProfile(tester, find.byKey(const Key('profile-delete')));
    await tester.tap(find.byKey(const Key('profile-delete')));
    await tester.pumpAndSettle();
    expect(find.text(MogoCopy.deleteAccountTitle), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-delete')), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pumpAndSettle();
    await scrollProfile(tester, find.byKey(const Key('profile-login')));
    expect(find.byKey(const Key('profile-login')), findsOneWidget);
  });

  testWidgets('dead-letter notice stays until the cook dismisses it', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mogo.dead.user:${FakeMogoBackend.userId}': '[{"id":"op-1","type":"pantry.create","statusCode":400,"payload":{"label":"Гурил","name":"гурил"}}]',
    });
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    await pumpApiApp(tester);
    await openProfile(tester);
    expect(find.byKey(const Key('sync-skipped-banner')), findsOneWidget);
    expect(find.text(MogoCopy.syncSkippedCount(1)), findsOneWidget);
    expect(find.text('Гурил'), findsOneWidget);
    final dismiss = tester.getSize(
      find.byKey(const Key('sync-skipped-dismiss')),
    );
    expect(dismiss.height, greaterThanOrEqualTo(48));
    expect(dismiss.width, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const Key('sync-skipped-dismiss')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sync-skipped-banner')), findsNothing);
  });

  testWidgets('dead-letter notice names the hidden remainder', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mogo.dead.user:${FakeMogoBackend.userId}': '[{"id":"1","type":"pantry.create","payload":{"label":"Нэг"}},{"id":"2","type":"pantry.create","payload":{"label":"Хоёр"}},{"id":"3","type":"pantry.create","payload":{"label":"Гурав"}},{"id":"4","type":"pantry.create","payload":{"label":"Дөрөв"}},{"id":"5","type":"pantry.create","payload":{"label":"Тав"}}]',
    });
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    await pumpApiApp(tester);
    await openProfile(tester);
    expect(find.text(MogoCopy.syncSkippedCount(5)), findsOneWidget);
    expect(find.text('Нэг'), findsOneWidget);
    expect(find.text('Хоёр'), findsOneWidget);
    expect(find.text('Гурав'), findsOneWidget);
    expect(find.text('Дөрөв'), findsNothing);
    expect(find.text(MogoCopy.syncSkippedMore(2)), findsOneWidget);
  });

  testWidgets('offline sync shows a Mongolian banner', (tester) async {
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    await pumpApiApp(tester);
    backend.offline = true;
    await tester.tap(find.byKey(MogoTab.grocery.navKey));
    await tester.pumpAndSettle();
    final garlic = find.widgetWithText(CheckboxListTile, 'Сармис');
    await tester.tap(garlic);
    await tester.pumpAndSettle();
    await openProfile(tester);
    expect(find.byKey(const Key('offline-banner')), findsOneWidget);
    expect(find.text(MogoCopy.offlineBanner), findsOneWidget);
  });

  testWidgets('auth screens fit a compact phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MogoApp(
        skipOnboarding: true,
        repository: MogoMemoryRepository.seeded(),
        apiBaseUrl: 'http://mogo.test',
        httpClient: backend.client,
        tokenStore: tokens,
      ),
    );
    await tester.pumpAndSettle();
    await openProfile(tester);
    await scrollProfile(tester, find.byKey(const Key('profile-login')));
    await tester.tap(find.byKey(const Key('profile-login')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final submit = tester.getSize(find.byKey(const Key('login-submit')));
    expect(submit.height, greaterThanOrEqualTo(48));
  });
}
