/// MVP gates. Flip a constant to bring a hidden surface back.
///
/// The widgets stay in source. A `false` flag leaves them out of the tree.
abstract final class MogoFeatures {
  static const bool showAssistant = false;
  static const bool showFakeProfile = false;

  /// «142 жор туршсан» is a painted count, not a stored total.
  static const bool showFakeCookedCount = false;
  static const bool showStreak = false;
  static const bool showFakeHomeSocial = false;
  static const bool showIngredientAiCard = false;
  static const bool showAddCollection = false;
  static const bool showStoreMode = false;
  static const bool showProfileAccountActions = false;
  static const bool showOnboardingLogin = false;

  /// Meal-plan snack row announces this instead of a fake add flow.
  static const bool snackComingSoon = true;
  static const String comingSoon = 'Тун удахгүй';
}
