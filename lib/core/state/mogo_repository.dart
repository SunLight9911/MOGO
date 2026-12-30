import 'mogo_user_state.dart';

/// Storage for MOGO user state.
///
/// [MogoStore] loads each collection once and saves the whole new value
/// of the collection that changed. [MogoMemoryRepository] is the seeded
/// in-memory implementation. [MogoPrefsRepository] stores the same
/// collections in shared_preferences. An API client can follow later
/// without changing the store. This interface does not describe HTTP
/// endpoints; those wait for a published contract.
///
/// Load and save return futures so a shared_preferences or HTTP
/// implementation can do real I/O. The in-memory repository completes
/// immediately.
abstract class MogoRepository {
  Future<Set<String>> loadFavorites();

  Future<void> saveFavorites(Set<String> ids);

  Future<List<MogoGroceryItem>> loadGrocery();

  Future<void> saveGrocery(List<MogoGroceryItem> items);

  Future<List<MogoPantryItem>> loadPantry();

  Future<void> savePantry(List<MogoPantryItem> items);

  Future<MogoPreferences> loadPreferences();

  Future<void> savePreferences(MogoPreferences preferences);

  Future<bool> loadOnboardingSeen();

  Future<void> saveOnboardingSeen({required bool seen});

  Future<MogoMealPlan> loadMealPlan(String weekStart);

  Future<void> saveMealPlan(MogoMealPlan plan);
}
