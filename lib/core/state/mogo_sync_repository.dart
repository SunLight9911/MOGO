import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/mogo_api_client.dart';
import '../api/mogo_api_exception.dart';
import '../api/mogo_api_mapping.dart';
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
  int _opSerial = 0;

  String? get offlineMessage => _offlineMessage;

  bool get isSignedIn => auth.isLoggedIn;

  static String migrationKey(String userId) => 'mogo.guest_merged.$userId';

  Future<void> activateGuest() async {
    store.activate(MogoNamespacedRepository.guestOwner);
  }

  Future<void> activateUser(String userId) async {
    store.activate(MogoNamespacedRepository.userOwner(userId));
  }

  Future<void> syncAfterLogin() async {
    final user = auth.user;
    if (!auth.isLoggedIn || user == null) {
      return;
    }
    await activateUser(user.id);
    try {
      await _mergeGuestOnce(user.id);
      await flushQueue();
      if (_queue(user.id).load().isEmpty) {
        await pullAll();
      }
      _clearOffline();
    } on MogoApiException catch (error) {
      _markOffline(error);
    }
  }

  Future<void> pullAll() async {
    if (!auth.isLoggedIn || auth.user == null) {
      return;
    }
    await localFavoritesFromServer();
    await localGroceryFromServer();
    await localPantryFromServer();
    await store.savePreferences(
      preferencesFromRemote(await client.getPreferences()),
    );
    final weekStart = mogoWeekStart();
    await store.saveMealPlan(
      mealPlanFromRemote(await client.getMealPlan(weekStart)),
    );
  }

  Future<void> localFavoritesFromServer() async {
    await store.saveFavorites(await client.listFavoriteIds());
  }

  Future<void> localGroceryFromServer() async {
    await store.saveGrocery(
      mogoCanonicalGrocery(<MogoGroceryItem>[
        for (final item in await client.listGroceryItems())
          groceryFromRemote(item),
      ]),
    );
  }

  Future<void> localPantryFromServer() async {
    await store.savePantry(
      mogoCanonicalPantry(<MogoPantryItem>[
        for (final item in await client.listPantryItems())
          pantryFromRemote(item),
      ]),
    );
  }

  @override
  Future<Set<String>> loadFavorites() async {
    await _ensureOwner();
    return store.loadFavorites();
  }

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    await _ensureOwner();
    final previous = await store.loadFavorites();
    await store.saveFavorites(ids);
    if (!_canQueue) {
      return;
    }
    for (final id in ids.difference(previous)) {
      await _enqueue('favorite.add', <String, Object?>{'recipeId': id});
    }
    for (final id in previous.difference(ids)) {
      await _enqueue('favorite.remove', <String, Object?>{'recipeId': id});
    }
    await _flushOrMarkOffline();
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() async {
    await _ensureOwner();
    return store.loadGrocery();
  }

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) async {
    await _ensureOwner();
    final previous = await store.loadGrocery();
    final next = mogoCanonicalGrocery(items);
    await store.saveGrocery(next);
    if (!_canQueue) {
      return;
    }
    final previousById = <String, MogoGroceryItem>{
      for (final item in previous) item.id: item,
    };
    final nextIds = <String>{for (final item in next) item.id};
    for (final item in next) {
      final before = previousById[item.id];
      if (before == null) {
        await _enqueue('grocery.create', _groceryPayload(item));
      } else if (before.checked != item.checked ||
          before.name != item.name ||
          before.note != item.note ||
          before.amount != item.amount ||
          before.group != item.group) {
        await _enqueue('grocery.update', _groceryPayload(item));
      }
    }
    for (final item in previous) {
      if (!nextIds.contains(item.id)) {
        await _enqueue('grocery.delete', <String, Object?>{'id': item.id});
      }
    }
    await _flushOrMarkOffline();
  }

  @override
  Future<List<MogoPantryItem>> loadPantry() async {
    await _ensureOwner();
    return store.loadPantry();
  }

  @override
  Future<void> savePantry(List<MogoPantryItem> items) async {
    await _ensureOwner();
    final previous = await store.loadPantry();
    final next = mogoCanonicalPantry(items);
    await store.savePantry(next);
    if (!_canQueue) {
      return;
    }
    final previousById = <String, MogoPantryItem>{
      for (final item in previous) item.id: item,
    };
    final nextIds = <String>{for (final item in next) item.id};
    for (final item in next) {
      if (!previousById.containsKey(item.id)) {
        await _enqueue('pantry.create', _pantryPayload(item));
      }
    }
    for (final item in previous) {
      if (!nextIds.contains(item.id)) {
        await _enqueue('pantry.delete', <String, Object?>{'id': item.id});
      }
    }
    await _flushOrMarkOffline();
  }

  @override
  Future<MogoPreferences> loadPreferences() async {
    await _ensureOwner();
    return store.loadPreferences();
  }

  @override
  Future<void> savePreferences(MogoPreferences preferences) async {
    await _ensureOwner();
    await store.savePreferences(preferences);
    if (!_canQueue) {
      return;
    }
    await _enqueue(
      'preferences.replace',
      preferencesToRemote(preferences).toJson(),
    );
    await _flushOrMarkOffline();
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
  Future<void> saveMealPlan(MogoMealPlan plan) async {
    await _ensureOwner();
    await store.saveMealPlan(plan);
    if (!_canQueue) {
      return;
    }
    await _enqueue('mealPlan.replace', <String, Object?>{
      'weekStart': plan.weekStart,
      ...mealPlanWriteBody(plan),
    });
    await _flushOrMarkOffline();
  }

  bool get _canQueue => auth.isLoggedIn && auth.user != null;

  Future<void> _ensureOwner() async {
    final user = auth.user;
    if (auth.isLoggedIn && user != null) {
      await activateUser(user.id);
    } else {
      await activateGuest();
    }
  }

  MogoSyncQueue _queue(String userId) => MogoSyncQueue(prefs, userId);

  Future<void> _enqueue(String type, Map<String, Object?> payload) async {
    final userId = auth.user!.id;
    _opSerial++;
    await _queue(userId).enqueue(
      MogoSyncOp(
        id: '${DateTime.now().microsecondsSinceEpoch}-$_opSerial',
        type: type,
        payload: payload,
      ),
    );
  }

  Future<void> _flushOrMarkOffline() async {
    try {
      await flushQueue();
      _clearOffline();
    } on MogoApiException catch (error) {
      _markOffline(error);
    }
  }

  /// Sends queued ops in order. Accepted ops are removed. The rest stay.
  Future<void> flushQueue() async {
    final user = auth.user;
    if (user == null) {
      return;
    }
    final queue = _queue(user.id);
    final ops = queue.load();
    while (ops.isNotEmpty) {
      final op = ops.first;
      try {
        await _apply(op);
        ops.removeAt(0);
        await queue.save(ops);
      } on MogoApiException catch (error) {
        if (error.statusCode == 404 || error.statusCode == 409) {
          ops.removeAt(0);
          await queue.save(ops);
          continue;
        }
        rethrow;
      }
    }
  }

  Future<void> _apply(MogoSyncOp op) async {
    switch (op.type) {
      case 'favorite.add':
        await client.addFavorite('${op.payload['recipeId']}');
      case 'favorite.remove':
        await client.removeFavorite('${op.payload['recipeId']}');
      case 'grocery.create':
        final created = await client.createGroceryItem(
          _groceryWriteFromPayload(op.payload),
        );
        await _replaceGroceryId(
          '${op.payload['id']}',
          groceryFromRemote(created),
        );
        await _rewriteQueuedIds(
          '${op.payload['id']}',
          created.id,
          types: const <String>{'grocery.update', 'grocery.delete'},
        );
      case 'grocery.update':
        final id = '${op.payload['id']}';
        if (mogoIsUuid(id)) {
          await client.updateGroceryItem(id, <String, Object?>{
            'name': op.payload['name'],
            'note': op.payload['note'],
            'amount': op.payload['amount'],
            'checked': op.payload['checked'] == true,
            'group': op.payload['group'],
          });
        }
      case 'grocery.delete':
        final id = '${op.payload['id']}';
        if (mogoIsUuid(id)) {
          await client.deleteGroceryItem(id);
        }
      case 'pantry.create':
        final created = await client.createPantryItem(
          _pantryWriteFromPayload(op.payload),
        );
        await _replacePantryId(
          '${op.payload['id']}',
          pantryFromRemote(created),
        );
        await _rewriteQueuedIds(
          '${op.payload['id']}',
          created.id,
          types: const <String>{'pantry.delete'},
        );
      case 'pantry.delete':
        final id = '${op.payload['id']}';
        if (mogoIsUuid(id)) {
          await client.deletePantryItem(id);
        }
      case 'preferences.replace':
        await client.replacePreferences(
          preferencesToRemote(await store.loadPreferences()),
        );
      case 'mealPlan.replace':
        final weekStart = '${op.payload['weekStart']}';
        final stored = await client.replaceMealPlan(
          weekStart,
          <String, Object?>{'days': op.payload['days']},
        );
        await store.saveMealPlan(mealPlanFromRemote(stored));
    }
  }

  Future<void> _mergeGuestOnce(String userId) async {
    if (prefs.getBool(migrationKey(userId)) == true) {
      return;
    }
    final guest = store.view(MogoNamespacedRepository.guestOwner);
    final userFavorites = await store.loadFavorites();
    for (final id in await guest.loadFavorites()) {
      if (userFavorites.add(id)) {
        await _enqueue('favorite.add', <String, Object?>{'recipeId': id});
      }
    }
    await store.saveFavorites(userFavorites);

    final userGrocery = List<MogoGroceryItem>.of(await store.loadGrocery());
    final groceryKeys = <String>{
      for (final item in userGrocery) mogoGroceryDedupeKey(item),
    };
    for (final item in await guest.loadGrocery()) {
      if (groceryKeys.add(mogoGroceryDedupeKey(item))) {
        userGrocery.add(item);
        await _enqueue('grocery.create', _groceryPayload(item));
      }
    }
    await store.saveGrocery(userGrocery);

    final userPantry = List<MogoPantryItem>.of(await store.loadPantry());
    final pantryKeys = <String>{
      for (final item in userPantry) mogoCanonicalName(item.name),
    };
    for (final item in await guest.loadPantry()) {
      if (pantryKeys.add(mogoCanonicalName(item.name))) {
        userPantry.add(item);
        await _enqueue('pantry.create', _pantryPayload(item));
      }
    }
    await store.savePantry(userPantry);

    final remotePreferences = await client.getPreferences();
    final serverPreferencesEmpty =
        remotePreferences.cuisines.isEmpty &&
        remotePreferences.diets.isEmpty &&
        remotePreferences.avoid.isEmpty &&
        remotePreferences.cookTime == null;
    final guestPreferences = await guest.loadPreferences();
    if (serverPreferencesEmpty &&
        guestPreferences != MogoPreferences.defaults) {
      await store.savePreferences(guestPreferences);
      await _enqueue(
        'preferences.replace',
        preferencesToRemote(guestPreferences).toJson(),
      );
    }

    final weekStart = mogoWeekStart();
    final remotePlan = mealPlanFromRemote(await client.getMealPlan(weekStart));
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
        await store.saveMealPlan(merged);
        await _enqueue('mealPlan.replace', <String, Object?>{
          'weekStart': merged.weekStart,
          ...mealPlanWriteBody(merged),
        });
      }
    }

    await prefs.setBool(migrationKey(userId), true);
  }

  Future<void> _rewriteQueuedIds(
    String from,
    String to, {
    required Set<String> types,
  }) async {
    final userId = auth.user?.id;
    if (userId == null || from == to) {
      return;
    }
    final queue = _queue(userId);
    final ops = queue.load();
    await queue.save(<MogoSyncOp>[
      for (final op in ops)
        if (types.contains(op.type) && op.payload['id'] == from)
          MogoSyncOp(
            id: op.id,
            type: op.type,
            payload: <String, Object?>{...op.payload, 'id': to},
          )
        else
          op,
    ]);
  }

  Future<void> _replaceGroceryId(
    String localId,
    MogoGroceryItem created,
  ) async {
    final items = await store.loadGrocery();
    await store.saveGrocery(<MogoGroceryItem>[
      for (final item in items)
        if (item.id == localId) created else item,
    ]);
  }

  Future<void> _replacePantryId(String localId, MogoPantryItem created) async {
    final items = await store.loadPantry();
    await store.savePantry(<MogoPantryItem>[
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

  void _markOffline(MogoApiException error) {
    if (!error.offline &&
        error.statusCode != null &&
        error.statusCode! < 500 &&
        error.statusCode != 401) {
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
}
