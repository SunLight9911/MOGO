import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/mogo_api_client.dart';
import '../api/mogo_api_exception.dart';
import '../api/mogo_api_mapping.dart';
import '../api/mogo_api_models.dart';
import '../api/mogo_auth_controller.dart';
import '../constants/mogo_copy.dart';
import 'mogo_repository.dart';
import 'mogo_user_state.dart';

/// Local-first [MogoRepository] that mirrors lists to the API when signed in.
///
/// Network failures keep the last local copy and set [offlineMessage].
/// Pending pushes are stored per collection so a restart cannot drop edits.
/// Guest data is snapshotted before the first login and restored on logout.
class MogoSyncRepository extends ChangeNotifier implements MogoRepository {
  MogoSyncRepository({
    required this.local,
    required this.client,
    required this.auth,
    required this.prefs,
  });

  final MogoRepository local;
  final MogoApiClient client;
  final MogoAuthController auth;
  final SharedPreferences prefs;

  String? _offlineMessage;

  String? get offlineMessage => _offlineMessage;

  bool get isSignedIn => auth.isLoggedIn;

  static const ownerKey = 'mogo.local_owner';
  static const guestOwner = 'guest';
  static const guestSnapshotKey = 'mogo.guest_snapshot';

  static String migrationKey(String userId) => 'mogo.migrated.$userId';

  static String pendingKey(String userId, String collection) =>
      'mogo.pending.$userId.$collection';

  Future<void> syncAfterLogin() async {
    if (!auth.isLoggedIn) {
      return;
    }
    try {
      await _prepareLocalForUser();
      await _pushPending();
      await _migrateIfNeeded();
      await pullAll();
      await _setOwner(auth.user?.id ?? guestOwner);
      _clearOffline();
    } on MogoApiException catch (error) {
      _markOffline(error);
    }
  }

  /// Restores the pre-login guest snapshot so the next account cannot
  /// inherit this user's synced lists.
  Future<void> restoreGuestLocal() async {
    final raw = prefs.getString(guestSnapshotKey);
    if (raw != null) {
      await _writeSnapshot(raw);
    }
    await _setOwner(guestOwner);
  }

  Future<List<MogoGroceryItem>> readGrocery() => local.loadGrocery();

  Future<List<MogoPantryItem>> readPantry() => local.loadPantry();

  Future<void> pullAll() async {
    if (!auth.isLoggedIn || auth.user == null) {
      return;
    }
    final userId = auth.user!.id;
    if (!_isPending(userId, 'favorites')) {
      await local.saveFavorites(await client.listFavoriteIds());
    }
    if (!_isPending(userId, 'grocery')) {
      await local.saveGrocery(
        mogoCanonicalGrocery(<MogoGroceryItem>[
          for (final item in await client.listGroceryItems())
            groceryFromRemote(item),
        ]),
      );
    }
    if (!_isPending(userId, 'pantry')) {
      await local.savePantry(
        mogoCanonicalPantry(<MogoPantryItem>[
          for (final item in await client.listPantryItems())
            pantryFromRemote(item),
        ]),
      );
    }
    if (!_isPending(userId, 'preferences')) {
      await local.savePreferences(
        preferencesFromRemote(await client.getPreferences()),
      );
    }
    if (!_isPending(userId, 'mealPlan')) {
      final weekStart = mogoWeekStart();
      await local.saveMealPlan(
        mealPlanFromRemote(await client.getMealPlan(weekStart)),
      );
    }
  }

  @override
  Future<Set<String>> loadFavorites() => local.loadFavorites();

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    final previous = await local.loadFavorites();
    await local.saveFavorites(ids);
    if (!auth.isLoggedIn) {
      return;
    }
    try {
      await _pushFavorites(previous, ids);
      await _setPending('favorites', false);
      _clearOffline();
    } on MogoApiException catch (error) {
      await _setPending('favorites', true);
      _markOffline(error);
    }
  }

  @override
  Future<List<MogoGroceryItem>> loadGrocery() => local.loadGrocery();

  @override
  Future<void> saveGrocery(List<MogoGroceryItem> items) async {
    final canonical = mogoCanonicalGrocery(items);
    await local.saveGrocery(canonical);
    if (!auth.isLoggedIn) {
      return;
    }
    try {
      final synced = await _pushGrocery(canonical);
      await local.saveGrocery(synced);
      await _setPending('grocery', false);
      _clearOffline();
    } on MogoApiException catch (error) {
      await _setPending('grocery', true);
      _markOffline(error);
    }
  }

  @override
  Future<List<MogoPantryItem>> loadPantry() => local.loadPantry();

  @override
  Future<void> savePantry(List<MogoPantryItem> items) async {
    final canonical = mogoCanonicalPantry(items);
    await local.savePantry(canonical);
    if (!auth.isLoggedIn) {
      return;
    }
    try {
      final synced = await _pushPantry(canonical);
      await local.savePantry(synced);
      await _setPending('pantry', false);
      _clearOffline();
    } on MogoApiException catch (error) {
      await _setPending('pantry', true);
      _markOffline(error);
    }
  }

  @override
  Future<MogoPreferences> loadPreferences() => local.loadPreferences();

  @override
  Future<void> savePreferences(MogoPreferences preferences) async {
    await local.savePreferences(preferences);
    if (!auth.isLoggedIn) {
      return;
    }
    try {
      await client.replacePreferences(preferencesToRemote(preferences));
      await _setPending('preferences', false);
      _clearOffline();
    } on MogoApiException catch (error) {
      await _setPending('preferences', true);
      _markOffline(error);
    }
  }

  @override
  Future<bool> loadOnboardingSeen() => local.loadOnboardingSeen();

  @override
  Future<void> saveOnboardingSeen({required bool seen}) {
    return local.saveOnboardingSeen(seen: seen);
  }

  @override
  Future<MogoMealPlan> loadMealPlan(String weekStart) {
    return local.loadMealPlan(weekStart);
  }

  @override
  Future<void> saveMealPlan(MogoMealPlan plan) async {
    await local.saveMealPlan(plan);
    if (!auth.isLoggedIn || plan.isEmpty) {
      return;
    }
    try {
      final stored = await client.replaceMealPlan(
        plan.weekStart,
        mealPlanWriteBody(plan),
      );
      await local.saveMealPlan(mealPlanFromRemote(stored));
      await _setPending('mealPlan', false);
      _clearOffline();
    } on MogoApiException catch (error) {
      await _setPending('mealPlan', true);
      _markOffline(error);
    }
  }

  Future<void> _prepareLocalForUser() async {
    final userId = auth.user?.id;
    if (userId == null) {
      return;
    }
    final owner = prefs.getString(ownerKey) ?? guestOwner;
    if (owner != guestOwner && owner != userId) {
      await restoreGuestLocal();
    }
    if ((prefs.getString(ownerKey) ?? guestOwner) == guestOwner &&
        prefs.getString(guestSnapshotKey) == null) {
      await prefs.setString(guestSnapshotKey, await _readSnapshot());
    }
  }

  Future<void> _migrateIfNeeded() async {
    final user = auth.user;
    if (user == null) {
      return;
    }
    final owner = prefs.getString(ownerKey) ?? guestOwner;
    if (owner != guestOwner && owner != user.id) {
      return;
    }
    final migrated = prefs.getBool(migrationKey(user.id)) == true;
    final guestChanged = await _guestLocalChanged();
    if (migrated && !guestChanged) {
      return;
    }
    if (owner != guestOwner && migrated) {
      return;
    }
    await _mergeLocalIntoServer();
    await prefs.setBool(migrationKey(user.id), true);
  }

  Future<bool> _guestLocalChanged() async {
    final snapshot = prefs.getString(guestSnapshotKey);
    if (snapshot == null) {
      return false;
    }
    if ((prefs.getString(ownerKey) ?? guestOwner) != guestOwner) {
      return false;
    }
    return snapshot != await _readSnapshot();
  }

  Future<void> _mergeLocalIntoServer() async {
    final remoteFavorites = await client.listFavoriteIds();
    final localFavorites = await local.loadFavorites();
    for (final id in localFavorites) {
      if (remoteFavorites.contains(id)) {
        continue;
      }
      try {
        await client.addFavorite(id);
        remoteFavorites.add(id);
      } on MogoApiException catch (error) {
        if (error.statusCode != 404) {
          rethrow;
        }
      }
    }
    await local.saveFavorites(<String>{...remoteFavorites, ...localFavorites});

    final remoteGrocery = await client.listGroceryItems();
    final remoteGroceryKeys = <String>{
      for (final item in remoteGrocery)
        mogoCanonicalName(item.ingredientName ?? item.name),
    };
    for (final item in await local.loadGrocery()) {
      final keyName = mogoCanonicalName(item.ingredientName);
      if (keyName.isEmpty || !remoteGroceryKeys.add(keyName)) {
        continue;
      }
      try {
        await client.createGroceryItem(groceryWriteBody(item));
      } on MogoApiException catch (error) {
        if (error.statusCode != 409) {
          rethrow;
        }
      }
    }

    final remotePantry = await client.listPantryItems();
    final remotePantryKeys = <String>{
      for (final item in remotePantry) mogoCanonicalName(item.name),
    };
    for (final item in await local.loadPantry()) {
      final keyName = mogoCanonicalName(item.name);
      if (keyName.isEmpty || !remotePantryKeys.add(keyName)) {
        continue;
      }
      await client.createPantryItem(pantryWriteBody(item));
    }

    final merged = mergePreferences(
      await local.loadPreferences(),
      await client.getPreferences(),
    );
    await client.replacePreferences(merged);

    final weekStart = mogoWeekStart();
    final remotePlan = mealPlanFromRemote(await client.getMealPlan(weekStart));
    final localPlan = await local.loadMealPlan(weekStart);
    if (remotePlan.isEmpty && !localPlan.isEmpty) {
      await client.replaceMealPlan(weekStart, mealPlanWriteBody(localPlan));
    }
  }

  Future<void> _pushPending() async {
    final userId = auth.user?.id;
    if (userId == null) {
      return;
    }
    if (_isPending(userId, 'favorites')) {
      await _pushFavorites(
        await client.listFavoriteIds(),
        await local.loadFavorites(),
      );
      await _setPending('favorites', false);
    }
    if (_isPending(userId, 'grocery')) {
      await local.saveGrocery(await _pushGrocery(await local.loadGrocery()));
      await _setPending('grocery', false);
    }
    if (_isPending(userId, 'pantry')) {
      await local.savePantry(await _pushPantry(await local.loadPantry()));
      await _setPending('pantry', false);
    }
    if (_isPending(userId, 'preferences')) {
      await client.replacePreferences(
        preferencesToRemote(await local.loadPreferences()),
      );
      await _setPending('preferences', false);
    }
    if (_isPending(userId, 'mealPlan')) {
      final plan = await local.loadMealPlan(mogoWeekStart());
      if (!plan.isEmpty) {
        await client.replaceMealPlan(plan.weekStart, mealPlanWriteBody(plan));
      }
      await _setPending('mealPlan', false);
    }
  }

  Future<void> _pushFavorites(Set<String> previous, Set<String> next) async {
    for (final id in next.difference(previous)) {
      try {
        await client.addFavorite(id);
      } on MogoApiException catch (error) {
        if (error.statusCode != 404) {
          rethrow;
        }
      }
    }
    for (final id in previous.difference(next)) {
      try {
        await client.removeFavorite(id);
      } on MogoApiException catch (error) {
        if (error.statusCode != 404) {
          rethrow;
        }
      }
    }
  }

  Future<List<MogoGroceryItem>> _pushGrocery(
    List<MogoGroceryItem> items,
  ) async {
    final remote = await client.listGroceryItems();
    final remoteById = <String, MogoRemoteGroceryItem>{
      for (final item in remote) item.id: item,
    };
    final kept = <String>{};
    final synced = <MogoGroceryItem>[];
    for (final item in items) {
      if (mogoIsUuid(item.id) && remoteById.containsKey(item.id)) {
        final current = remoteById[item.id]!;
        kept.add(item.id);
        if (current.checked != item.checked ||
            current.name != item.name ||
            current.note != item.note ||
            current.amount != item.amount ||
            current.group != item.group) {
          final updated = await client.updateGroceryItem(
            item.id,
            <String, Object?>{
              'name': item.name,
              'note': item.note,
              'amount': item.amount,
              'checked': item.checked,
              'group': item.group,
            },
          );
          synced.add(groceryFromRemote(updated));
        } else {
          synced.add(item);
        }
        continue;
      }
      try {
        final created = await client.createGroceryItem(groceryWriteBody(item));
        kept.add(created.id);
        synced.add(groceryFromRemote(created));
      } on MogoApiException catch (error) {
        if (error.statusCode != 409) {
          rethrow;
        }
        MogoRemoteGroceryItem? match;
        for (final remoteItem in remote) {
          if (mogoCanonicalName(remoteItem.ingredientName ?? remoteItem.name) ==
              mogoCanonicalName(item.ingredientName)) {
            match = remoteItem;
            break;
          }
        }
        if (match != null) {
          kept.add(match.id);
          synced.add(groceryFromRemote(match));
        } else {
          synced.add(item);
        }
      }
    }
    for (final item in remote) {
      if (!kept.contains(item.id)) {
        await client.deleteGroceryItem(item.id);
      }
    }
    return mogoCanonicalGrocery(synced);
  }

  Future<List<MogoPantryItem>> _pushPantry(List<MogoPantryItem> items) async {
    final remote = await client.listPantryItems();
    final remoteById = <String, MogoRemotePantryItem>{
      for (final item in remote) item.id: item,
    };
    final kept = <String>{};
    final synced = <MogoPantryItem>[];
    for (final item in items) {
      if (mogoIsUuid(item.id) && remoteById.containsKey(item.id)) {
        kept.add(item.id);
        synced.add(item);
        continue;
      }
      final created = await client.createPantryItem(pantryWriteBody(item));
      kept.add(created.id);
      synced.add(pantryFromRemote(created).copyWithDetail(item));
    }
    for (final item in remote) {
      if (!kept.contains(item.id)) {
        await client.deletePantryItem(item.id);
      }
    }
    return mogoCanonicalPantry(synced);
  }

  bool _isPending(String userId, String collection) {
    return prefs.getBool(pendingKey(userId, collection)) == true;
  }

  Future<void> _setPending(String collection, bool pending) async {
    final userId = auth.user?.id;
    if (userId == null) {
      return;
    }
    await prefs.setBool(pendingKey(userId, collection), pending);
  }

  Future<void> _setOwner(String owner) async {
    await prefs.setString(ownerKey, owner);
  }

  Future<String> _readSnapshot() async {
    final plan = await local.loadMealPlan(mogoWeekStart());
    return jsonEncode(<String, Object?>{
      'favorites': (await local.loadFavorites()).toList()..sort(),
      'grocery': <Object?>[
        for (final item in await local.loadGrocery())
          <String, Object?>{
            'id': item.id,
            'name': item.name,
            'note': item.note,
            'amount': item.amount,
            'checked': item.checked,
            'group': item.group,
            'ingredientName': item.ingredientName,
          },
      ],
      'pantry': <Object?>[
        for (final item in await local.loadPantry())
          <String, Object?>{
            'id': item.id,
            'name': item.name,
            'label': item.label,
            'detail': item.detail,
            'expiryLabel': item.expiryLabel,
          },
      ],
      'preferences': preferencesToRemote(await local.loadPreferences())
          .toJson(),
      'mealPlan': mealPlanWriteBody(plan),
      'weekStart': plan.weekStart,
    });
  }

  Future<void> _writeSnapshot(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return;
    }
    final map = decoded.map((key, value) => MapEntry(key.toString(), value));
    final favorites = map['favorites'];
    await local.saveFavorites(<String>{
      if (favorites is List)
        for (final id in favorites)
          if (id is String) id,
    });
    final grocery = map['grocery'];
    await local.saveGrocery(<MogoGroceryItem>[
      if (grocery is List)
        for (final item in grocery)
          if (item is Map)
            MogoGroceryItem(
              id: '${item['id']}',
              name: '${item['name']}',
              note: '${item['note'] ?? ''}',
              amount: '${item['amount']}',
              checked: item['checked'] == true,
              group: '${item['group']}',
              ingredientName: '${item['ingredientName'] ?? item['name']}',
            ),
    ]);
    final pantry = map['pantry'];
    await local.savePantry(<MogoPantryItem>[
      if (pantry is List)
        for (final item in pantry)
          if (item is Map)
            MogoPantryItem(
              id: '${item['id']}',
              name: '${item['name']}',
              label: '${item['label']}',
              detail: '${item['detail']}',
              expiryLabel: item['expiryLabel'] as String?,
            ),
    ]);
    final preferences = map['preferences'];
    if (preferences is Map) {
      await local.savePreferences(
        preferencesFromRemote(
          MogoRemotePreferences.fromJson(mogoJsonMap(preferences)),
        ),
      );
    }
    final weekStart = map['weekStart'] is String
        ? map['weekStart']! as String
        : mogoWeekStart();
    await local.saveMealPlan(MogoMealPlan.empty(weekStart));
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

extension on MogoPantryItem {
  MogoPantryItem copyWithDetail(MogoPantryItem local) {
    return MogoPantryItem(
      id: id,
      name: name,
      label: label,
      detail: local.detail,
      expiryLabel: local.expiryLabel ?? expiryLabel,
    );
  }
}
