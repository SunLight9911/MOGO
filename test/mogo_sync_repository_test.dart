import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/api/mogo_api_client.dart';
import 'package:mogo/core/api/mogo_auth_controller.dart';
import 'package:mogo/core/api/mogo_token_store.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_sync_repository.dart';
import 'package:mogo/core/state/mogo_user_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_mogo_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeMogoBackend backend;
  late MogoMemoryTokenStore tokens;
  late MogoApiClient client;
  late MogoAuthController auth;
  late MogoMemoryRepository local;
  late MogoSyncRepository sync;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    backend = FakeMogoBackend();
    tokens = MogoMemoryTokenStore();
    client = MogoApiClient(
      baseUrl: 'http://mogo.test',
      tokens: tokens,
      httpClient: backend.client,
    );
    auth = MogoAuthController(
      client: client,
      tokens: tokens,
      prefs: await SharedPreferences.getInstance(),
    );
    local = MogoMemoryRepository.seeded();
    await local.saveFavorites(<String>{'bansh'});
    sync = MogoSyncRepository(
      local: local,
      client: client,
      auth: auth,
      prefs: await SharedPreferences.getInstance(),
    );
  });

  tearDown(() {
    sync.dispose();
    auth.dispose();
    client.close();
  });

  test('first login merges local favorites without duplicates', () async {
    backend.favorites.addAll(<String>{'bansh', 'tsuivan'});
    expect(
      await auth.login(email: backend.email, password: backend.password),
      isTrue,
    );
    await sync.syncAfterLogin();

    expect(await local.loadFavorites(), <String>{'bansh', 'tsuivan'});
    expect(backend.favorites, <String>{'bansh', 'tsuivan'});
    expect(
      (await SharedPreferences.getInstance()).getBool(
        MogoSyncRepository.migrationKey(FakeMogoBackend.userId),
      ),
      isTrue,
    );

    await sync.syncAfterLogin();
    expect(backend.favorites.where((id) => id == 'bansh'), hasLength(1));
  });

  test('writes favorites through to the server when signed in', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await sync.saveFavorites(<String>{'bansh', 'khorkhoghome'});
    expect(backend.favorites, containsAll(<String>['bansh', 'khorkhoghome']));
  });

  test('network errors keep local data and set a Mongolian banner', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.offline = true;
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    expect(await local.loadFavorites(), <String>{'bansh', 'tsuivan'});
    expect(sync.offlineMessage, contains('Сүлжээнд холбогдож чадсангүй'));
  });

  test('grocery writes replace local ids with server UUIDs', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.saveGrocery(<MogoGroceryItem>[
      const MogoGroceryItem(
        id: 'grocery-0',
        name: 'Сонгино',
        note: 'нэг',
        amount: '1 ш',
        checked: false,
        group: 'Ногоо, жимс',
        ingredientName: 'сонгино',
      ),
    ]);
    final stored = await local.loadGrocery();
    expect(stored, hasLength(1));
    expect(stored.single.id, isNot('grocery-0'));
    expect(backend.grocery, hasLength(1));
  });

  test('offline edit survives restart and is pushed before pull', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.offline = true;
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    expect(
      (await SharedPreferences.getInstance()).getBool(
        MogoSyncRepository.pendingKey(FakeMogoBackend.userId, 'favorites'),
      ),
      isTrue,
    );

    sync.dispose();
    auth.dispose();
    client.close();

    backend.offline = false;
    client = MogoApiClient(
      baseUrl: 'http://mogo.test',
      tokens: tokens,
      httpClient: backend.client,
    );
    auth = MogoAuthController(
      client: client,
      tokens: tokens,
      prefs: await SharedPreferences.getInstance(),
    );
    sync = MogoSyncRepository(
      local: local,
      client: client,
      auth: auth,
      prefs: await SharedPreferences.getInstance(),
    );
    expect(
      await auth.login(email: backend.email, password: backend.password),
      isTrue,
    );
    await sync.syncAfterLogin();
    expect(backend.favorites, containsAll(<String>['bansh', 'tsuivan']));
    expect(
      await local.loadFavorites(),
      containsAll(<String>['bansh', 'tsuivan']),
    );
  });

  test(
    'logout then another login does not copy the previous account',
    () async {
      await auth.login(email: backend.email, password: backend.password);
      await sync.syncAfterLogin();
      await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
      expect(backend.favorites, contains('tsuivan'));

      await auth.logout();
      await sync.restoreGuestLocal();
      expect(await local.loadFavorites(), <String>{'bansh'});

      backend.accountId = FakeMogoBackend.userBId;
      backend.email = 'other@mogo.test';
      backend.favorites
        ..clear()
        ..add('khorkhoghome');
      backend.grocery.clear();
      backend.pantry.clear();
      expect(
        await auth.login(email: backend.email, password: backend.password),
        isTrue,
      );
      await sync.syncAfterLogin();
      expect(backend.favorites, isNot(contains('tsuivan')));
      expect(await local.loadFavorites(), isNot(contains('tsuivan')));
      expect(await local.loadFavorites(), contains('khorkhoghome'));
    },
  );
}
