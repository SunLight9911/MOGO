import 'package:flutter_test/flutter_test.dart';
import 'package:mogo/core/api/mogo_api_client.dart';
import 'package:mogo/core/api/mogo_auth_controller.dart';
import 'package:mogo/core/api/mogo_token_store.dart';
import 'package:mogo/core/api/mogo_api_mapping.dart';
import 'package:mogo/core/state/mogo_memory_repository.dart';
import 'package:mogo/core/state/mogo_prefs_repository.dart';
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
    auth = MogoAuthController(
      client: client,
      tokens: tokens,
      prefs: prefs,
      onAccountDeleted: (userId) => sync.forgetUser(userId),
    );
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
      expect(await sync.loadFavorites(), isEmpty);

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
    await sync.saveFavorites(<String>{'mantuu'});
    expect(await sync.loadFavorites(), <String>{'mantuu'});

    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await auth.logout();
    await sync.activateGuest();
    expect(await sync.loadFavorites(), <String>{'mantuu'});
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
      expect(await sync.loadFavorites(), isEmpty);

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
            meal: 'Өдрийн хоол',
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

  test('queued grocery check keeps the server id after create', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await sync.saveGrocery(const <MogoGroceryItem>[]);
    backend.offline = true;
    const created = MogoGroceryItem(
      id: 'grocery-local',
      name: 'Сонгино',
      note: '',
      amount: '1 ш',
      checked: false,
      group: 'Ногоо, жимс',
      ingredientName: 'сонгино',
    );
    await sync.saveGrocery(const <MogoGroceryItem>[created]);
    await sync.saveGrocery(<MogoGroceryItem>[created.copyWith(checked: true)]);
    backend.offline = false;
    await sync.flushQueue();
    expect(
      backend.grocery.where((item) => item['ingredientName'] == 'сонгино'),
      hasLength(1),
    );
    expect(
      backend.grocery.singleWhere(
        (item) => item['ingredientName'] == 'сонгино',
      )['checked'],
      isTrue,
    );
  });

  test('a save during an in-flight flush is not dropped', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.delayMs = 60;
    final first = sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    await Future<void>.delayed(const Duration(milliseconds: 15));
    final second = sync.saveFavorites(<String>{
      'bansh',
      'tsuivan',
      'khorkhoghome',
    });
    await Future.wait(<Future<void>>[first, second]);
    backend.delayMs = 0;
    expect(
      backend.favorites,
      containsAll(<String>['bansh', 'tsuivan', 'khorkhoghome']),
    );
    expect(
      MogoSyncQueue(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      isEmpty,
    );
  });

  test('a permanent pantry 400 does not block later queue work', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.rejectPantryNames.add('арвай');
    await sync.savePantry(<MogoPantryItem>[
      ...await sync.loadPantry(),
      const MogoPantryItem(
        id: 'pantry-barley',
        name: 'арвай',
        label: 'Арвай',
        detail: '1 ш',
      ),
    ]);
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    expect(backend.favorites, contains('tsuivan'));
    expect(
      MogoSyncQueue(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      isEmpty,
    );
    expect(
      MogoDeadLetter(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      isNotEmpty,
    );
    expect(sync.deadLetterCount, 1);
    expect(sync.deadLetterLabels, contains('Арвай'));
    await sync.syncAfterLogin();
    expect(sync.deadLetterCount, 1);
    await sync.dismissDeadLetters();
    expect(sync.deadLetterCount, 0);
    expect(
      MogoDeadLetter(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      isEmpty,
    );
  });

  test(
    'an oversized pantry name is dead-lettered instead of dropped',
    () async {
      await auth.login(email: backend.email, password: backend.password);
      await sync.syncAfterLogin();
      final before = backend.pantry.length;
      await sync.savePantry(<MogoPantryItem>[
        ...await sync.loadPantry(),
        MogoPantryItem(
          id: 'pantry-long',
          name: 'а' * 81,
          label: 'Урт нэр',
          detail: '1 ш',
        ),
      ]);
      expect(backend.pantry, hasLength(before));
      expect(
        MogoSyncQueue(
          await SharedPreferences.getInstance(),
          FakeMogoBackend.userId,
        ).load(),
        isEmpty,
      );
      expect(sync.deadLetterCount, 1);
      expect(sync.deadLetterLabels, contains('Урт нэр'));
    },
  );

  test('invalid preferences and grocery writes become dead letters', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await sync.savePreferences(
      MogoPreferences(avoid: <String>[for (var i = 0; i < 51; i++) 'орц$i']),
    );
    expect(sync.deadLetterCount, 1);
    expect(backend.preferences['avoid'], isEmpty);

    await sync.saveGrocery(<MogoGroceryItem>[
      ...await sync.loadGrocery(),
      MogoGroceryItem(
        id: 'grocery-long',
        name: 'а' * 121,
        note: '',
        amount: '1 ш',
        checked: false,
        group: 'Бусад',
        ingredientName: 'урт',
      ),
    ]);
    expect(sync.deadLetterCount, 2);
    expect(
      MogoSyncQueue(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      isEmpty,
    );
  });

  test('dismissDeadLetters waits for the same serial lock as writes', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    backend.rejectPantryNames.add('арвай');
    await sync.savePantry(<MogoPantryItem>[
      ...await sync.loadPantry(),
      const MogoPantryItem(
        id: 'pantry-barley',
        name: 'арвай',
        label: 'Арвай',
        detail: '1 ш',
      ),
    ]);
    expect(sync.deadLetterCount, 1);

    backend.rejectPantryNames.add('шар будаа');
    final current = await sync.loadPantry();
    final dismissed = sync.dismissDeadLetters();
    final saved = sync.savePantry(<MogoPantryItem>[
      ...current,
      const MogoPantryItem(
        id: 'pantry-millet',
        name: 'шар будаа',
        label: 'Шар будаа',
        detail: '1 ш',
      ),
    ]);
    await Future.wait(<Future<void>>[dismissed, saved]);
    expect(sync.deadLetterCount, 1);
    expect(sync.deadLetterLabels, contains('Шар будаа'));
    expect(
      MogoDeadLetter(
        await SharedPreferences.getInstance(),
        FakeMogoBackend.userId,
      ).load(),
      hasLength(1),
    );
  });

  test('first login does not duplicate pantry already on the server', () async {
    await store.saveGrocery(const <MogoGroceryItem>[]);
    await store.savePantry(const <MogoPantryItem>[
      MogoPantryItem(
        id: 'guest-onion',
        name: 'сонгино',
        label: 'Сонгино',
        detail: '1 ш',
      ),
    ]);
    backend.pantry.add(<String, Object?>{
      'id': '22222222-2222-4222-8222-000000000077',
      'name': 'сонгино',
      'label': 'Сонгино',
      'amount': 1,
      'unit': 'ш',
      'note': '1 ш',
      'category': 'Ногоо, жимс',
      'place': 'Шүүгээ',
    });
    backend.grocery.add(<String, Object?>{
      'id': '22222222-2222-4222-8222-000000000078',
      'name': 'Сонгино',
      'note': '',
      'amount': '1 ш',
      'checked': false,
      'group': 'Ногоо, жимс',
      'ingredientName': 'сонгино',
      'unit': 'ш',
      'origin': 'manual',
      'planWeek': null,
    });
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    expect(
      backend.pantry.where((item) => item['name'] == 'сонгино'),
      hasLength(1),
    );

    backend.grocery.add(<String, Object?>{
      'id': '22222222-2222-4222-8222-000000000079',
      'name': 'Лууван',
      'note': '',
      'amount': '1 ш',
      'checked': false,
      'group': 'Ногоо, жимс',
      'ingredientName': 'лууван',
      'unit': 'ш',
      'origin': 'manual',
      'planWeek': null,
    });
    await sync.saveGrocery(<MogoGroceryItem>[
      ...await sync.loadGrocery(),
      const MogoGroceryItem(
        id: 'grocery-dup',
        name: 'Лууван',
        note: '',
        amount: '1 ш',
        checked: true,
        group: 'Ногоо, жимс',
        ingredientName: 'лууван',
      ),
    ]);
    expect(
      backend.grocery.where((item) => item['ingredientName'] == 'лууван'),
      hasLength(1),
    );
    final mapped = (await sync.loadGrocery()).singleWhere(
      (item) => item.ingredientName == 'лууван',
    );
    expect(mapped.id, isNot('grocery-dup'));
    await sync.saveGrocery(<MogoGroceryItem>[
      for (final item in await sync.loadGrocery())
        item.ingredientName == 'лууван' ? item.copyWith(checked: true) : item,
    ]);
    expect(
      backend.grocery.singleWhere(
        (item) => item['ingredientName'] == 'лууван',
      )['checked'],
      isTrue,
    );
  });

  test('logout during sync does not write into the guest namespace', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    backend.delayMs = 80;
    final pending = sync.pullAll();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await auth.logout();
    await sync.activateGuest();
    await pending;
    backend.delayMs = 0;
    expect(await sync.loadFavorites(), isEmpty);
    expect(
      await store.view(MogoNamespacedRepository.guestOwner).loadFavorites(),
      isEmpty,
    );
  });

  test('legacy prefs keys migrate into the guest namespace', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mogo.favorites': '["bansh"]',
    });
    final prefs = await SharedPreferences.getInstance();
    final namespaced = MogoNamespacedRepository(prefs);
    await namespaced.migrateLegacyData();
    expect(await namespaced.loadFavorites(), <String>{'bansh'});
    expect(prefs.getString('mogo.favorites'), '["bansh"]');
  });

  test('merged guest data does not flow into the next account', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    expect(backend.favorites, contains('bansh'));
    await auth.logout();
    await sync.activateGuest();
    expect(await sync.loadFavorites(), isEmpty);

    backend.accountId = FakeMogoBackend.userBId;
    backend.email = 'other@mogo.test';
    backend.favorites.clear();
    expect(
      await auth.login(email: backend.email, password: backend.password),
      isTrue,
    );
    await sync.syncAfterLogin();
    expect(backend.favorites, isNot(contains('bansh')));
    expect(await sync.loadFavorites(), isNot(contains('bansh')));
  });

  test('upgrade with a session copies legacy data into that user', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mogo.favorites': '["bansh"]',
    });
    final prefs = await SharedPreferences.getInstance();
    final namespaced = MogoNamespacedRepository(prefs);
    await namespaced.migrateLegacyData(userId: FakeMogoBackend.userId);
    expect(
      await namespaced
          .view(MogoNamespacedRepository.userOwner(FakeMogoBackend.userId))
          .loadFavorites(),
      <String>{'bansh'},
    );
    expect(
      await namespaced
          .view(MogoNamespacedRepository.guestOwner)
          .loadFavorites(),
      isEmpty,
    );
  });

  test('deleting an account wipes its namespace, queue, and id map', () async {
    await auth.login(email: backend.email, password: backend.password);
    await sync.syncAfterLogin();
    await sync.saveFavorites(<String>{'bansh', 'tsuivan'});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      MogoSyncQueue(prefs, FakeMogoBackend.userId).key,
      '[]',
    );
    await MogoIdMap(prefs, FakeMogoBackend.userId).put('local', 'server');
    expect(await auth.deleteAccount(), isTrue);
    expect(
      prefs.getKeys().where(
        (key) =>
            key.startsWith('mogo.ns.user:${FakeMogoBackend.userId}.') ||
            key == 'mogo.ops.user:${FakeMogoBackend.userId}' ||
            key == 'mogo.ids.user:${FakeMogoBackend.userId}' ||
            key == 'mogo.dead.user:${FakeMogoBackend.userId}' ||
            key == MogoSyncRepository.migrationKey(FakeMogoBackend.userId),
      ),
      isEmpty,
    );
  });

  test('legacy meal plan survives upgrade without a favorites key', () async {
    final weekStart = mogoWeekStart();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'mogo.grocery': '[{"id":"g1","name":"Сонгино","note":"","amount":"1 ш","checked":false,"group":"Ногоо","ingredientName":"сонгино"}]',
      'mogo.meal_plan':
          '{"weekStart":"$weekStart","slots":[{"id":"s1","date":"$weekStart","meal":"Өдрийн хоол","time":"12:30","recipeId":"bansh"}]}',
    });
    final prefs = await SharedPreferences.getInstance();
    final namespaced = MogoNamespacedRepository(prefs);
    await namespaced.migrateLegacyData();
    await namespaced.seedGuestFrom(MogoPrefsRepository(prefs));
    final plan = await namespaced.loadMealPlan(weekStart);
    expect(plan.slots, hasLength(1));
    expect(plan.slots.single.recipeId, 'bansh');
    expect(await namespaced.loadGrocery(), isNotEmpty);
  });
}
