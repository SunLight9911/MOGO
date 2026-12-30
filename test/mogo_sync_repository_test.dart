import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/api/mogo_api_client.dart';
import 'package:mogo/core/api/mogo_auth_controller.dart';
import 'package:mogo/core/api/mogo_token_store.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_namespaced_repository.dart';
import 'package:mogo/core/state/mogo_sync_queue.dart';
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
  late MogoNamespacedRepository store;
  late MogoSyncRepository sync;

  Future<void> openSync() async {
    final prefs = await SharedPreferences.getInstance();
    store = MogoNamespacedRepository(prefs);
    await store.seedGuestFrom(local);
    client = MogoApiClient(
      baseUrl: 'http://mogo.test',
      tokens: tokens,
      httpClient: backend.client,
    );
    auth = MogoAuthController(client: client, tokens: tokens, prefs: prefs);
    sync = MogoSyncRepository(
      store: store,
      client: client,
      auth: auth,
      prefs: prefs,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    backend = FakeMogoBackend();
    tokens = MogoMemoryTokenStore();
    local = MogoMemoryRepository.seeded();
    await local.saveFavorites(<String>{'bansh'});
    await openSync();
  });

  tearDown(() {
    sync.dispose();
    auth.dispose();
    client.close();
  });

  test('first login merges guest favorites without duplicates', () async {
    backend.favorites.addAll(<String>{'bansh', 'tsuivan'});
    expect(
      await auth.login(email: backend.email, password: backend.password),
      isTrue,
    );
    await sync.syncAfterLogin();

    expect(await sync.loadFavorites(), <String>{'bansh', 'tsuivan'});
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

  test('guest merge is additive and does not delete server items', () async {
    backend.favorites.add('khorkhoghome');
    backend.grocery.add(<String, Object?>{
      'id': '22222222-2222-4222-8222-000000000099',
      'name': 'Серверийн мөр',
      'note': '',
      'amount': '1 ш',
      'checked': false,
      'group': 'Бусад',
      'ingredientName': 'сервер',
      'origin': 'manual',
    });
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    expect(backend.favorites, containsAll(<String>['bansh', 'khorkhoghome']));
    expect(
      backend.grocery.any((item) => item['ingredientName'] == 'сервер'),
      isTrue,
    );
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
    expect(await sync.loadFavorites(), <String>{'bansh', 'tsuivan'});
    expect(sync.offlineMessage, contains('Сүлжээнд холбогдож чадсангүй'));
  });

  test('grocery writes replace local ids with server UUIDs', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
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
    final stored = await sync.loadGrocery();
    expect(stored.any((item) => item.ingredientName == 'сонгино'), isTrue);
    expect(
      stored.firstWhere((item) => item.ingredientName == 'сонгино').id,
      isNot('grocery-0'),
    );
  });

  test('offline edit survives restart and is pushed before pull', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.offline = true;
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    expect(
      MogoSyncQueue(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      isNotEmpty,
    );

    sync.dispose();
    auth.dispose();
    client.close();

    backend.offline = false;
    await openSync();
    expect(
      await auth.login(email: backend.email, password: backend.password),
      isTrue,
    );
    await sync.syncAfterLogin();
    expect(backend.favorites, containsAll(<String>['bansh', 'tsuivan']));
    expect(
      await sync.loadFavorites(),
      containsAll(<String>['bansh', 'tsuivan']),
    );
  });

  test(
    'logout with unsynced edits does not push guest data on re-login',
    () async {
      backend.favorites.add('khorkhoghome');
      await auth.login(email: backend.email, password: backend.password);
      await sync.syncAfterLogin();
      backend.offline = true;
      await sync.saveFavorites(<String>{'bansh', 'tsuivan', 'khorkhoghome'});
      await auth.logout();
      await sync.activateGuest();
      expect(await sync.loadFavorites(), <String>{'bansh'});

      backend.offline = false;
      await auth.login(email: backend.email, password: backend.password);
      await sync.syncAfterLogin();
      expect(backend.favorites, contains('khorkhoghome'));
      expect(backend.favorites, contains('tsuivan'));
      expect(await sync.loadFavorites(), contains('khorkhoghome'));
    },
  );

  test('guest edits after logout stay in the guest namespace', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await auth.logout();
    await sync.activateGuest();
    await sync.saveFavorites(<String>{'bansh', 'mantuu'});
    expect(await sync.loadFavorites(), <String>{'bansh', 'mantuu'});

    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await auth.logout();
    await sync.activateGuest();
    expect(await sync.loadFavorites(), <String>{'bansh', 'mantuu'});
  });

  test(
    'later favorite toggle still sends the earlier offline change',
    () async {
      await auth.login(email: backend.email, password: backend.password);
      await sync.syncAfterLogin();
      backend.offline = true;
      await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
      backend.offline = false;
      await sync.saveFavorites(<String>{'bansh', 'tsuivan', 'khorkhoghome'});
      expect(
        backend.favorites,
        containsAll(<String>['bansh', 'tsuivan', 'khorkhoghome']),
      );
    },
  );

  test('queue keeps unsent ops after a partial network failure', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.offline = true;
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    await sync.saveGrocery(<MogoGroceryItem>[
      ...await sync.loadGrocery(),
      const MogoGroceryItem(
        id: 'grocery-offline',
        name: 'Лууван',
        note: '',
        amount: '1 ш',
        checked: false,
        group: 'Ногоо, жимс',
        ingredientName: 'лууван',
      ),
    ]);
    final queue = MogoSyncQueue(
      await SharedPreferences.getInstance(),
      FakeMogoBackend.userId,
    );
    expect(queue.load().length, greaterThanOrEqualTo(2));
    backend.offline = false;
    await sync.flushQueue();
    expect(queue.load(), isEmpty);
    expect(backend.favorites, contains('tsuivan'));
    expect(
      backend.grocery.any((item) => item['ingredientName'] == 'лууван'),
      isTrue,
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
      await sync.activateGuest();
      expect(await sync.loadFavorites(), <String>{'bansh'});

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
      expect(await sync.loadFavorites(), isNot(contains('tsuivan')));
      expect(await sync.loadFavorites(), contains('khorkhoghome'));
    },
  );

  test(
    'two meal-plan weeks keep the same ingredient after pull and save',
    () async {
      await store.saveGrocery(const <MogoGroceryItem>[]);
      backend.grocery.addAll(<Map<String, Object?>>[
        <String, Object?>{
          'id': '22222222-2222-4222-8222-000000000011',
          'name': 'Сонгино',
          'note': '',
          'amount': '1 ш',
          'checked': false,
          'group': 'Жороос',
          'ingredientName': 'сонгино',
          'unit': 'ш',
          'origin': 'meal-plan',
          'planWeek': '2026-12-28',
        },
        <String, Object?>{
          'id': '22222222-2222-4222-8222-000000000012',
          'name': 'Сонгино',
          'note': '',
          'amount': '1 ш',
          'checked': false,
          'group': 'Жороос',
          'ingredientName': 'сонгино',
          'unit': 'ш',
          'origin': 'meal-plan',
          'planWeek': '2027-01-04',
        },
      ]);
      await auth.login(email: backend.email, password: backend.password);
      await sync.syncAfterLogin();
      final pulled = await sync.loadGrocery();
      expect(
        pulled.where((item) => item.ingredientName == 'сонгино'),
        hasLength(2),
      );
      final next = <MogoGroceryItem>[
        for (final item in pulled)
          item.id == '22222222-2222-4222-8222-000000000011'
              ? item.copyWith(checked: true)
              : item,
      ];
      await sync.saveGrocery(next);
      expect(backend.grocery, hasLength(greaterThanOrEqualTo(2)));
      expect(
        backend.grocery.where((item) => item['planWeek'] == '2027-01-04'),
        isNotEmpty,
      );
      expect(
        backend.grocery.where((item) => item['planWeek'] == '2026-12-28'),
        isNotEmpty,
      );
      expect(
        (await sync.loadGrocery()).where(
          (item) => item.ingredientName == 'сонгино',
        ),
        hasLength(2),
      );
    },
  );

  test('clearing a meal plan is saved to the server', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    const weekStart = '2026-12-28';
    await sync.saveMealPlan(
      const MogoMealPlan(
        weekStart: weekStart,
        slots: <MogoMealSlot>[
          MogoMealSlot(
            id: 'slot-1',
            date: '2026-12-28',
            meal: 'lunch',
            time: '12:30',
            recipeId: 'bansh',
          ),
        ],
      ),
    );
    expect(
      (backend.mealPlan['days'] as List<Object?>).any((day) {
        final slots = (day as Map)['slots'] as List<Object?>;
        return slots.isNotEmpty;
      }),
      isTrue,
    );
    await sync.saveMealPlan(MogoMealPlan.empty(weekStart));
    expect(await sync.loadMealPlan(weekStart), isA<MogoMealPlan>());
    expect((await sync.loadMealPlan(weekStart)).isEmpty, isTrue);
    expect(
      (backend.mealPlan['days'] as List<Object?>).every((day) {
        final slots = (day as Map)['slots'] as List<Object?>;
        return slots.isEmpty;
      }),
      isTrue,
    );
  });

  test('legacy prefs keys migrate into the guest namespace', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mogo.favorites': '["bansh"]',
    });
    final prefs = await SharedPreferences.getInstance();
    final namespaced = MogoNamespacedRepository(prefs);
    await namespaced.migrateLegacyGuestData();
    expect(await namespaced.loadFavorites(), <String>{'bansh'});
    expect(prefs.getString('mogo.favorites'), '["bansh"]');
  });
}
