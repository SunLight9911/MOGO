import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/mogo_api_client.dart';
import '../api/mogo_api_exception.dart';
import '../api/mogo_api_limits.dart';
import '../api/mogo_api_mapping.dart';
import '../api/mogo_api_models.dart';
import '../api/mogo_auth_controller.dart';
import '../constants/mogo_copy.dart';
import 'mogo_namespaced_repository.dart';
import 'mogo_repository.dart';
import 'mogo_sync_queue.dart';
import 'mogo_user_state.dart';

/// Local-first repository over owner-scoped storage.
///
/// Guest and each signed-in user keep separate lists. Logout only switches
/// the active namespace. Pending work is an ordered per-user queue that is
/// flushed before any pull. Guest data is merged into an account once, as
/// additive creates.
class MogoSyncRepository extends ChangeNotifier implements MogoRepository {
  MogoSyncRepository({
    required this.store,
    required this.client,
    required this.auth,
    required this.prefs,
  });

  final MogoNamespacedRepository store;
  final MogoApiClient client;
  final MogoAuthController auth;
  final SharedPreferences prefs;

  String? _offlineMessage;
  List<String> _deadLetterLabels = <String>[];
  int _opSerial = 0;
  int _epoch = 0;
  Future<void> _mutex = Future<void>.value();

  String? get offlineMessage => _offlineMessage;

  List<String> get deadLetterLabels =>
      List<String>.unmodifiable(_deadLetterLabels);

  int get deadLetterCount => _deadLetterLabels.length;

  bool get isSignedIn => auth.isLoggedIn;

  static String migrationKey(String userId) => 'mogo.guest_merged.$userId';

  Future<void> activateGuest() async {
    _epoch++;
    store.activate(MogoNamespacedRepository.guestOwner);
    _deadLetterLabels = <String>[];
    notifyListeners();
  }

  Future<void> activateUser(String userId) async {
    store.activate(MogoNamespacedRepository.userOwner(userId));
    _loadDeadLetters(userId);
  }

  /// Hides the saved-change notice and drops that user's dead letters.
  Future<void> dismissDeadLetters() {
    return _serialized(() async {
      final userId = auth.user?.id;
      if (userId == null) {
        return;
      }
      await MogoDeadLetter(prefs, userId).clear();
      _deadLetterLabels = <String>[];
      notifyListeners();
    });
  }

  Future<void> syncAfterLogin() {
    return _serialized(() async {
      final user = auth.user;
      if (!auth.isLoggedIn || user == null) {
        return;
      }
      final session = _capture(user.id);
      await activateUser(user.id);
      try {
        await _mergeGuestOnce(session);
        if (!_alive(session)) {
          return;
        }
        await _flushLocked(session);
        if (_alive(session) && _queue(session.userId).load().isEmpty) {
          await _pullLocked(session);
        }
        if (_alive(session)) {
          _clearOffline();
          _loadDeadLetters(session.userId);
        }
      } on MogoApiException catch (error) {
        if (_alive(session)) {
          _markRetryable(error);
        }
      }
    });
  }

  Future<void> pullAll() {
    return _serialized(() async {
      final user = auth.user;
      if (!auth.isLoggedIn || user == null) {
        return;
      }
      await _pullLocked(_capture(user.id));
    });
  }

  @override
  Future<Set<String>> loadFavorites() async {
    await _ensureOwner();
    return store.loadFavorites();
  }

  @override
  Future<void> saveFavorites(Set<String> ids) {
    return _serialized(() async {
      await _ensureOwner();
      final previous = await store.loadFavorites();
      await store.saveFavorites(ids);
      final session = _sessionOrNull();
      if (session == null) {
        return;
      }
      for (final id in ids.difference(previous)) {
        if (mogoFavoriteWriteError(id) != null) {
          await _rejectLocal(session.userId, 'favorite.add', <String, Object?>{
            'recipeId': id,
          });
          continue;
        }
        await _enqueue(session.userId, 'favorite.add', <String, Object?>{
          'recipeId': id,
        });
      }
      for (final id in previous.difference(ids)) {
        if (mogoFavoriteWriteError(id) != null) {
          await _rejectLocal(
            session.userId,
            'favorite.remove',
            <String, Object?>{'recipeId': id},
          );
          continue;
        }
        await _enqueue(session.userId, 'favorite.remove', <String, Object?>{
          'recipeId': id,
        });
      }
      await _flushOrMark(session);
    });
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() async {
    await _ensureOwner();
    return store.loadGrocery();
  }

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) {
    return _serialized(() async {
      await _ensureOwner();
      final previous = await store.loadGrocery();
      final next = mogoCanonicalGrocery(items);
      await store.saveGrocery(next);
      final session = _sessionOrNull();
      if (session == null) {
        return;
      }
      final previousById = <String, MogoGroceryItem>{
        for (final item in previous) item.id: item,
      };
      final nextIds = <String>{for (final item in next) item.id};
      for (final item in next) {
        final before = previousById[item.id];
        final changed =
            before == null ||
            before.checked != item.checked ||
            before.name != item.name ||
            before.note != item.note ||
            before.amount != item.amount ||
            before.group != item.group;
        if (!changed) {
          continue;
        }
        if (mogoGroceryWriteError(item) != null) {
          await _rejectLocal(
            session.userId,
            before == null ? 'grocery.create' : 'grocery.update',
            _groceryPayload(item),
          );
          continue;
        }
        if (before == null) {
          await _enqueue(
            session.userId,
            'grocery.create',
            _groceryPayload(item),
          );
        } else {
          await _enqueue(
            session.userId,
            'grocery.update',
            _groceryPayload(item),
          );
        }
      }
      for (final item in previous) {
        if (!nextIds.contains(item.id)) {
          await _enqueue(session.userId, 'grocery.delete', <String, Object?>{
            'id': item.id,
          });
        }
      }
      await _flushOrMark(session);
    });
  }

  @override
  Future<List<MogoPantryItem>> loadPantry() async {
    await _ensureOwner();
    return store.loadPantry();
  }

  @override
  Future<void> savePantry(List<MogoPantryItem> items) {
    return _serialized(() async {
      await _ensureOwner();
      final previous = await store.loadPantry();
      final next = mogoCanonicalPantry(items);
      await store.savePantry(next);
      final session = _sessionOrNull();
      if (session == null) {
        return;
      }
      final previousById = <String, MogoPantryItem>{
        for (final item in previous) item.id: item,
      };
      final nextIds = <String>{for (final item in next) item.id};
      for (final item in next) {
        if (previousById.containsKey(item.id)) {
          continue;
        }
        if (mogoPantryWriteError(item) != null) {
          await _rejectLocal(
            session.userId,
            'pantry.create',
            _pantryPayload(item),
          );
          continue;
        }
        await _enqueue(session.userId, 'pantry.create', _pantryPayload(item));
      }
      for (final item in previous) {
        if (!nextIds.contains(item.id)) {
          await _enqueue(session.userId, 'pantry.delete', <String, Object?>{
            'id': item.id,
          });
        }
      }
      await _flushOrMark(session);
    });
  }

  @override
  Future<MogoPreferences> loadPreferences() async {
    await _ensureOwner();
    return store.loadPreferences();
  }

  @override
  Future<void> savePreferences(MogoPreferences preferences) {
    return _serialized(() async {
      await _ensureOwner();
      await store.savePreferences(preferences);
      final session = _sessionOrNull();
      if (session == null) {
        return;
      }
      if (mogoPreferencesWriteError(preferences) != null) {
        await _rejectLocal(
          session.userId,
          'preferences.replace',
          preferencesToRemote(preferences).toJson(),
        );
        return;
      }
      await _enqueue(
        session.userId,
        'preferences.replace',
        preferencesToRemote(preferences).toJson(),
      );
      await _flushOrMark(session);
    });
  }

  @override
  Future<bool> loadOnboardingSeen() => store.loadOnboardingSeen();

  @override
  Future<void> saveOnboardingSeen({required bool seen}) {
    return store.saveOnboardingSeen(seen: seen);
  }

  @override
  Future<MogoMealPlan> loadMealPlan(String weekStart) async {
    await _ensureOwner();
    return store.loadMealPlan(weekStart);
  }

  @override
  Future<void> saveMealPlan(MogoMealPlan plan) {
    return _serialized(() async {
      await _ensureOwner();
      await store.saveMealPlan(plan);
      final session = _sessionOrNull();
      if (session == null) {
        return;
      }
      if (mogoMealPlanWriteError(plan) != null) {
        await _rejectLocal(
          session.userId,
          'mealPlan.replace',
          <String, Object?>{
            'weekStart': plan.weekStart,
            ...mealPlanWriteBody(plan),
          },
        );
        return;
      }
      await _enqueue(session.userId, 'mealPlan.replace', <String, Object?>{
        'weekStart': plan.weekStart,
        ...mealPlanWriteBody(plan),
      });
      await _flushOrMark(session);
    });
  }

  /// Sends queued ops in order. Accepted ops are removed from the latest queue.
  Future<void> flushQueue() {
    return _serialized(() async {
      final session = _sessionOrNull();
      if (session == null) {
        return;
      }
      await _flushLocked(session);
    });
  }

  Future<void> _pullLocked(_SyncSession session) async {
    if (!_alive(session)) {
      return;
    }
    final view = _view(session.userId);
    final favorites = await client.listFavoriteIds();
    if (!_alive(session)) {
      return;
    }
    await view.saveFavorites(favorites);

    final grocery = mogoCanonicalGrocery(<MogoGroceryItem>[
      for (final item in await client.listGroceryItems())
        groceryFromRemote(item),
    ]);
    if (!_alive(session)) {
      return;
    }
    await view.saveGrocery(grocery);

    final pantry = mogoCanonicalPantry(<MogoPantryItem>[
      for (final item in await client.listPantryItems()) pantryFromRemote(item),
    ]);
    if (!_alive(session)) {
      return;
    }
    await view.savePantry(pantry);

    final preferences = preferencesFromRemote(await client.getPreferences());
    if (!_alive(session)) {
      return;
    }
    await view.savePreferences(preferences);

    final weekStart = mogoWeekStart();
    final plan = mealPlanFromRemote(await client.getMealPlan(weekStart));
    if (!_alive(session)) {
      return;
    }
    await view.saveMealPlan(plan);
  }

  Future<void> _ensureOwner() async {
    final user = auth.user;
    if (auth.isLoggedIn && user != null) {
      await activateUser(user.id);
    } else {
      await activateGuest();
    }
  }

  MogoSyncQueue _queue(String userId) => MogoSyncQueue(prefs, userId);

  MogoIdMap _ids(String userId) => MogoIdMap(prefs, userId);

  MogoNamespacedRepository _view(String userId) {
    return store.view(MogoNamespacedRepository.userOwner(userId));
  }

  _SyncSession _capture(String userId) =>
      _SyncSession(userId: userId, epoch: _epoch);

  _SyncSession? _sessionOrNull() {
    final user = auth.user;
    if (!auth.isLoggedIn || user == null) {
      return null;
    }
    return _capture(user.id);
  }

  bool _alive(_SyncSession session) {
    return auth.isLoggedIn &&
        auth.user?.id == session.userId &&
        _epoch == session.epoch;
  }

  /// Records a change that failed client validation so it is never silent.
  Future<void> _rejectLocal(
    String userId,
    String type,
    Map<String, Object?> payload,
  ) async {
    _opSerial++;
    await MogoDeadLetter(prefs, userId).add(
      MogoSyncOp(
        id: '${DateTime.now().microsecondsSinceEpoch}-$_opSerial',
        type: type,
        payload: payload,
      ),
      statusCode: 400,
    );
    _loadDeadLetters(userId);
  }

  Future<void> _enqueue(
    String userId,
    String type,
    Map<String, Object?> payload,
  ) async {
    _opSerial++;
    await _queue(userId).enqueue(
      MogoSyncOp(
        id: '${DateTime.now().microsecondsSinceEpoch}-$_opSerial',
        type: type,
        payload: payload,
      ),
    );
  }

  Future<void> _flushOrMark(_SyncSession session) async {
    try {
      await _flushLocked(session);
      if (_alive(session)) {
        _clearOffline();
        _loadDeadLetters(session.userId);
      }
    } on MogoApiException catch (error) {
      if (_alive(session)) {
        _markRetryable(error);
      }
    }
  }

  Future<void> _flushLocked(_SyncSession session) async {
    final queue = _queue(session.userId);
    while (_alive(session)) {
      final ops = queue.load();
      if (ops.isEmpty) {
        return;
      }
      final op = ops.first;
      try {
        await _apply(session, op);
        if (!_alive(session)) {
          return;
        }
        await queue.remove(op.id);
      } on MogoApiException catch (error) {
        if (_isPermanent(error)) {
          await MogoDeadLetter(
            prefs,
            session.userId,
          ).add(op, statusCode: error.statusCode);
          await queue.remove(op.id);
          if (_alive(session)) {
            _loadDeadLetters(session.userId);
          }
          continue;
        }
        rethrow;
      }
    }
  }

  Future<void> _apply(_SyncSession session, MogoSyncOp op) async {
    if (!_alive(session)) {
      return;
    }
    switch (op.type) {
      case 'favorite.add':
        await client.addFavorite('${op.payload['recipeId']}');
      case 'favorite.remove':
        await client.removeFavorite('${op.payload['recipeId']}');
      case 'grocery.create':
        await _createGrocery(session, op);
      case 'grocery.update':
        final id = _resolvedId(session.userId, '${op.payload['id']}');
        if (!mogoIsUuid(id)) {
          throw MogoApiException.http(
            statusCode: 422,
            code: 'unmapped_id',
            message: 'Grocery id is not mapped.',
          );
        }
        await client.updateGroceryItem(id, <String, Object?>{
          'name': op.payload['name'],
          'note': op.payload['note'],
          'amount': op.payload['amount'],
          'checked': op.payload['checked'] == true,
          'group': op.payload['group'],
        });
      case 'grocery.delete':
        final id = _resolvedId(session.userId, '${op.payload['id']}');
        if (mogoIsUuid(id)) {
          await client.deleteGroceryItem(id);
        }
      case 'pantry.create':
        await _createPantry(session, op);
      case 'pantry.delete':
        final id = _resolvedId(session.userId, '${op.payload['id']}');
        if (mogoIsUuid(id)) {
          await client.deletePantryItem(id);
        }
      case 'preferences.replace':
        await client.replacePreferences(
          MogoRemotePreferences.fromJson(op.payload),
        );
      case 'mealPlan.replace':
        final weekStart = '${op.payload['weekStart']}';
        final stored = await client.replaceMealPlan(
          weekStart,
          <String, Object?>{'days': op.payload['days']},
        );
        if (!_alive(session)) {
          return;
        }
        await _view(session.userId).saveMealPlan(mealPlanFromRemote(stored));
    }
  }

  Future<void> _createGrocery(_SyncSession session, MogoSyncOp op) async {
    final clientId = '${op.payload['id']}';
    MogoRemoteGroceryItem created;
    try {
      created = await client.createGroceryItem(
        _groceryWriteFromPayload(op.payload),
      );
    } on MogoApiException catch (error) {
      if (error.statusCode != 409) {
        rethrow;
      }
      final existing = await _findGrocery(op.payload);
      if (existing == null) {
        rethrow;
      }
      created = existing;
    }
    if (!_alive(session)) {
      await _rememberId(session.userId, clientId, created.id);
      return;
    }
    await _rememberId(session.userId, clientId, created.id);
    await _replaceGroceryId(
      session.userId,
      clientId,
      groceryFromRemote(created),
    );
    await _queue(session.userId).rewriteIds(
      clientId,
      created.id,
      types: const <String>{'grocery.update', 'grocery.delete'},
    );
  }

  Future<void> _createPantry(_SyncSession session, MogoSyncOp op) async {
    final clientId = '${op.payload['id']}';
    final name = mogoCanonicalName('${op.payload['name']}');
    if (name.isEmpty || name.length > 80) {
      throw MogoApiException.http(
        statusCode: 400,
        code: 'validation_error',
        message: 'Pantry name is invalid.',
      );
    }
    final existing = await _findPantry(name);
    final MogoRemotePantryItem created;
    if (existing != null) {
      created = existing;
    } else {
      created = await client.createPantryItem(
        _pantryWriteFromPayload(op.payload),
      );
    }
    if (!_alive(session)) {
      await _rememberId(session.userId, clientId, created.id);
      return;
    }
    await _rememberId(session.userId, clientId, created.id);
    await _replacePantryId(session.userId, clientId, pantryFromRemote(created));
    await _queue(
      session.userId,
    ).rewriteIds(clientId, created.id, types: const <String>{'pantry.delete'});
  }

  Future<MogoRemoteGroceryItem?> _findGrocery(
    Map<String, Object?> payload,
  ) async {
    final want = mogoGroceryDedupeKey(
      MogoGroceryItem(
        id: '${payload['id']}',
        name: '${payload['name']}',
        note: '${payload['note'] ?? ''}',
        amount: '${payload['amount']}',
        checked: payload['checked'] == true,
        group: '${payload['group']}',
        ingredientName: '${payload['ingredientName'] ?? payload['name']}',
        origin: payload['origin'] is String
            ? payload['origin']! as String
            : 'manual',
        planWeek: payload['planWeek'] as String?,
        unit: payload['unit'] as String?,
      ),
    );
    for (final item in await client.listGroceryItems()) {
      if (mogoGroceryDedupeKey(groceryFromRemote(item)) == want) {
        return item;
      }
    }
    return null;
  }

  Future<MogoRemotePantryItem?> _findPantry(String name) async {
    for (final item in await client.listPantryItems()) {
      if (mogoCanonicalName(item.name) == name) {
        return item;
      }
    }
    return null;
  }

  Future<void> _rememberId(
    String userId,
    String clientId,
    String serverId,
  ) async {
    if (clientId == serverId) {
      return;
    }
    await _ids(userId).put(clientId, serverId);
  }

  String _resolvedId(String userId, String id) => _ids(userId).resolve(id);

  Future<void> _mergeGuestOnce(_SyncSession session) async {
    if (prefs.getBool(migrationKey(session.userId)) == true) {
      return;
    }
    if (!_alive(session)) {
      return;
    }
    final view = _view(session.userId);
    final guest = store.view(MogoNamespacedRepository.guestOwner);

    final serverFavorites = await client.listFavoriteIds();
    if (!_alive(session)) {
      return;
    }
    final userFavorites = <String>{
      ...await view.loadFavorites(),
      ...serverFavorites,
    };
    for (final id in await guest.loadFavorites()) {
      if (userFavorites.add(id)) {
        if (mogoFavoriteWriteError(id) != null) {
          await _rejectLocal(session.userId, 'favorite.add', <String, Object?>{
            'recipeId': id,
          });
          continue;
        }
        await _enqueue(session.userId, 'favorite.add', <String, Object?>{
          'recipeId': id,
        });
      }
    }
    await view.saveFavorites(userFavorites);

    final serverGrocery = <MogoGroceryItem>[
      for (final item in await client.listGroceryItems())
        groceryFromRemote(item),
    ];
    if (!_alive(session)) {
      return;
    }
    final userGrocery = List<MogoGroceryItem>.of(<MogoGroceryItem>[
      ...await view.loadGrocery(),
      ...serverGrocery,
    ]);
    final groceryKeys = <String>{
      for (final item in userGrocery) mogoGroceryDedupeKey(item),
    };
    for (final item in await guest.loadGrocery()) {
      if (groceryKeys.add(mogoGroceryDedupeKey(item))) {
        userGrocery.add(item);
        if (mogoGroceryWriteError(item) != null) {
          await _rejectLocal(
            session.userId,
            'grocery.create',
            _groceryPayload(item),
          );
          continue;
        }
        await _enqueue(session.userId, 'grocery.create', _groceryPayload(item));
      }
    }
    await view.saveGrocery(mogoCanonicalGrocery(userGrocery));

    final serverPantry = <MogoPantryItem>[
      for (final item in await client.listPantryItems()) pantryFromRemote(item),
    ];
    if (!_alive(session)) {
      return;
    }
    final userPantry = List<MogoPantryItem>.of(<MogoPantryItem>[
      ...await view.loadPantry(),
      ...serverPantry,
    ]);
    final pantryKeys = <String>{
      for (final item in userPantry) mogoCanonicalName(item.name),
    };
    for (final item in await guest.loadPantry()) {
      if (pantryKeys.add(mogoCanonicalName(item.name))) {
        userPantry.add(item);
        if (mogoPantryWriteError(item) != null) {
          await _rejectLocal(
            session.userId,
            'pantry.create',
            _pantryPayload(item),
          );
          continue;
        }
        await _enqueue(session.userId, 'pantry.create', _pantryPayload(item));
      }
    }
    await view.savePantry(mogoCanonicalPantry(userPantry));

    final remotePreferences = await client.getPreferences();
    if (!_alive(session)) {
      return;
    }
    final serverPreferencesEmpty =
        remotePreferences.cuisines.isEmpty &&
        remotePreferences.diets.isEmpty &&
        remotePreferences.avoid.isEmpty &&
        remotePreferences.cookTime == null;
    final guestPreferences = await guest.loadPreferences();
    if (serverPreferencesEmpty &&
        guestPreferences != MogoPreferences.defaults) {
      await view.savePreferences(guestPreferences);
      if (mogoPreferencesWriteError(guestPreferences) != null) {
        await _rejectLocal(
          session.userId,
          'preferences.replace',
          preferencesToRemote(guestPreferences).toJson(),
        );
      } else {
        await _enqueue(
          session.userId,
          'preferences.replace',
          preferencesToRemote(guestPreferences).toJson(),
        );
      }
    }

    final weekStart = mogoWeekStart();
    final remotePlan = mealPlanFromRemote(await client.getMealPlan(weekStart));
    if (!_alive(session)) {
      return;
    }
    final guestPlan = await guest.loadMealPlan(weekStart);
    if (!guestPlan.isEmpty) {
      final mergedSlots = <MogoMealSlot>[...remotePlan.slots];
      final seen = <String>{
        for (final slot in remotePlan.slots)
          '${slot.date}|${slot.meal}|${slot.recipeId}',
      };
      for (final slot in guestPlan.slots) {
        final key = '${slot.date}|${slot.meal}|${slot.recipeId}';
        if (seen.add(key)) {
          mergedSlots.add(slot);
        }
      }
      if (mergedSlots.length != remotePlan.slots.length) {
        final merged = MogoMealPlan(weekStart: weekStart, slots: mergedSlots);
        await view.saveMealPlan(merged);
        if (mogoMealPlanWriteError(merged) != null) {
          await _rejectLocal(
            session.userId,
            'mealPlan.replace',
            <String, Object?>{
              'weekStart': merged.weekStart,
              ...mealPlanWriteBody(merged),
            },
          );
        } else {
          await _enqueue(session.userId, 'mealPlan.replace', <String, Object?>{
            'weekStart': merged.weekStart,
            ...mealPlanWriteBody(merged),
          });
        }
      }
    }

    if (_alive(session)) {
      await prefs.setBool(migrationKey(session.userId), true);
      await store.clearGuest();
    }
  }

  /// Drops a deleted account's lists, queue, id map, and dead letters.
  Future<void> forgetUser(String userId) async {
    await store.clearUser(userId);
    await prefs.remove(_queue(userId).key);
    await prefs.remove(_ids(userId).key);
    await prefs.remove(MogoDeadLetter(prefs, userId).key);
    await prefs.remove(migrationKey(userId));
    if (auth.user?.id == userId) {
      _deadLetterLabels = <String>[];
      notifyListeners();
    }
  }

  Future<void> _replaceGroceryId(
    String userId,
    String localId,
    MogoGroceryItem created,
  ) async {
    final view = _view(userId);
    final items = await view.loadGrocery();
    await view.saveGrocery(<MogoGroceryItem>[
      for (final item in items)
        if (item.id == localId) created else item,
    ]);
  }

  Future<void> _replacePantryId(
    String userId,
    String localId,
    MogoPantryItem created,
  ) async {
    final view = _view(userId);
    final items = await view.loadPantry();
    await view.savePantry(<MogoPantryItem>[
      for (final item in items)
        if (item.id == localId) created else item,
    ]);
  }

  Map<String, Object?> _groceryPayload(MogoGroceryItem item) {
    return <String, Object?>{
      'id': item.id,
      'name': item.name,
      'note': item.note,
      'amount': item.amount,
      'checked': item.checked,
      'group': item.group,
      'ingredientName': item.ingredientName,
      'origin': item.origin,
      'planWeek': item.planWeek,
      'unit': item.unit,
    };
  }

  Map<String, Object?> _pantryPayload(MogoPantryItem item) {
    return <String, Object?>{
      'id': item.id,
      'name': item.name,
      'label': item.label,
      'detail': item.detail,
      'expiryLabel': item.expiryLabel,
    };
  }

  Map<String, Object?> _groceryWriteFromPayload(Map<String, Object?> payload) {
    return groceryWriteBody(
      MogoGroceryItem(
        id: '${payload['id']}',
        name: '${payload['name']}',
        note: '${payload['note'] ?? ''}',
        amount: '${payload['amount']}',
        checked: payload['checked'] == true,
        group: '${payload['group']}',
        ingredientName: '${payload['ingredientName'] ?? payload['name']}',
        origin: payload['origin'] is String
            ? payload['origin']! as String
            : 'manual',
        planWeek: payload['planWeek'] as String?,
        unit: payload['unit'] as String?,
      ),
    );
  }

  Map<String, Object?> _pantryWriteFromPayload(Map<String, Object?> payload) {
    return pantryWriteBody(
      MogoPantryItem(
        id: '${payload['id']}',
        name: '${payload['name']}',
        label: '${payload['label']}',
        detail: '${payload['detail']}',
        expiryLabel: payload['expiryLabel'] as String?,
      ),
    );
  }

  bool _isPermanent(MogoApiException error) {
    if (error.offline) {
      return false;
    }
    final status = error.statusCode;
    if (status == null) {
      return false;
    }
    if (status == 401 || status == 408 || status == 429 || status >= 500) {
      return false;
    }
    return status >= 400;
  }

  void _markRetryable(MogoApiException error) {
    if (!error.offline &&
        error.statusCode != null &&
        error.statusCode! < 500 &&
        error.statusCode != 401 &&
        error.statusCode != 408 &&
        error.statusCode != 429) {
      return;
    }
    _offlineMessage = MogoCopy.offlineBanner;
    notifyListeners();
  }

  void _clearOffline() {
    if (_offlineMessage == null) {
      return;
    }
    _offlineMessage = null;
    notifyListeners();
  }

  void _loadDeadLetters(String userId) {
    _deadLetterLabels = <String>[
      for (final entry in MogoDeadLetter(prefs, userId).load())
        mogoDeadLetterLabel(entry),
    ];
    notifyListeners();
  }

  Future<T> _serialized<T>(Future<T> Function() action) {
    final previous = _mutex;
    final gate = Completer<void>();
    _mutex = gate.future;
    return previous.then((_) => action()).whenComplete(gate.complete);
  }
}

class _SyncSession {
  const _SyncSession({required this.userId, required this.epoch});

  final String userId;
  final int epoch;
}
