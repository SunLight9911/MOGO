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
/// First login for a user merges device data into the server once.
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
  bool _pendingPush = false;

  String? get offlineMessage => _offlineMessage;

  bool get isSignedIn => auth.isLoggedIn;

  static String migrationKey(String userId) => 'mogo.migrated.$userId';

  Future<void> syncAfterLogin() async {
    if (!auth.isLoggedIn) {
      return;
    }
    try {
      if (_pendingPush) {
        await _pushLocalSnapshot();
      }
      await _migrateIfNeeded();
      await pullAll();
      _clearOffline();
    } on MogoApiException catch (error) {
      _markOffline(error);
    }
  }

  /// Reloads grocery ids after a save so the store can keep server UUIDs.
  Future<List<MogoGroceryItem>> readGrocery() => local.loadGrocery();

  Future<List<MogoPantryItem>> readPantry() => local.loadPantry();

  Future<void> pullAll() async {
    if (!auth.isLoggedIn) {
      return;
    }
    final favorites = await client.listFavoriteIds();
    await local.saveFavorites(favorites);
    final grocery = mogoCanonicalGrocery(<MogoGroceryItem>[
      for (final item in await client.listGroceryItems())
        groceryFromRemote(item),
    ]);
    await local.saveGrocery(grocery);
    final pantry = mogoCanonicalPantry(<MogoPantryItem>[
      for (final item in await client.listPantryItems()) pantryFromRemote(item),
    ]);
    await local.savePantry(pantry);
    final preferences = preferencesFromRemote(await client.getPreferences());
    await local.savePreferences(preferences);
    final weekStart = mogoWeekStart();
    final plan = mealPlanFromRemote(await client.getMealPlan(weekStart));
    await local.saveMealPlan(plan);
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
      _pendingPush = false;
      _clearOffline();
    } on MogoApiException catch (error) {
      _pendingPush = true;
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
      _pendingPush = false;
      _clearOffline();
    } on MogoApiException catch (error) {
      _pendingPush = true;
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
      _pendingPush = false;
      _clearOffline();
    } on MogoApiException catch (error) {
      _pendingPush = true;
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
      _pendingPush = false;
      _clearOffline();
    } on MogoApiException catch (error) {
      _pendingPush = true;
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
      _pendingPush = false;
      _clearOffline();
    } on MogoApiException catch (error) {
      _pendingPush = true;
      _markOffline(error);
    }
  }

  Future<void> _migrateIfNeeded() async {
    final user = auth.user;
    if (user == null) {
      return;
    }
    final key = migrationKey(user.id);
    if (prefs.getBool(key) == true) {
      return;
    }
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

    await prefs.setBool(key, true);
  }

  Future<void> _pushLocalSnapshot() async {
    await _pushFavorites(
      await client.listFavoriteIds(),
      await local.loadFavorites(),
    );
    await _pushGrocery(await local.loadGrocery());
    await _pushPantry(await local.loadPantry());
    await client.replacePreferences(
      preferencesToRemote(await local.loadPreferences()),
    );
    final plan = await local.loadMealPlan(mogoWeekStart());
    if (!plan.isEmpty) {
      await client.replaceMealPlan(plan.weekStart, mealPlanWriteBody(plan));
    }
    _pendingPush = false;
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

  void _markOffline(MogoApiException error) {
    if (!error.offline && error.statusCode != null && error.statusCode! < 500) {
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
