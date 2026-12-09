import 'mogo_user_state.dart';

/// Storage for MOGO user state.
///
/// [MogoStore] loads each collection once and saves the whole new value
/// of the collection that changed. [MogoMemoryRepository] is the seeded
/// in-memory implementation. A later change can add shared_preferences,
/// and after that an API client, without changing the store. This
/// interface does not describe HTTP endpoints; those wait for a published
/// contract.
///
/// Methods are synchronous so the store can build immediately. An async
/// backend preloads, then hands the repository to the store.
abstract class MogoRepository {
  Set<String> loadFavorites();

  void saveFavorites(Set<String> ids);

  List<MogoGroceryItem> loadGrocery();

  void saveGrocery(List<MogoGroceryItem> items);

  List<MogoPantryItem> loadPantry();

  void savePantry(List<MogoPantryItem> items);

  MogoPreferences loadPreferences();

  void savePreferences(MogoPreferences preferences);

  bool loadOnboardingSeen();

  void saveOnboardingSeen({required bool seen});
}
