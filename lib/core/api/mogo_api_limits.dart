import '../state/mogo_user_state.dart';
import 'mogo_api_mapping.dart';

/// OpenAPI write limits used before a change is queued.
class MogoApiLimits {
  static const pantryNameMax = 80;
  static const pantryLabelMax = 120;
  static const pantryNoteMax = 200;
  static const groceryNameMax = 120;
  static const groceryNoteMax = 200;
  static const groceryAmountMax = 40;
  static const groceryGroupMax = 80;
  static const groceryIngredientMax = 80;
  static const groceryUnitMax = 32;
  static const avoidMax = 80;
  static const avoidItemsMax = 50;
  static const mealNoteMax = 80;
  static const mealSlotsPerDayMax = 8;
  static const recipeIdMax = 64;
  static const cuisineItemsMax = 20;
  static const dietItemsMax = 20;
  static const cuisineMax = 80;
  static const dietMax = 80;
  static const emailMin = 3;
  static const emailMax = 254;
  static const passwordMin = 8;
  static const passwordMax = 128;
  static const loginPasswordMin = 1;
  static const displayNameMax = 80;
  static const pantryAmountMin = 0;
  static const pantryAmountMax = 100000;
  static const servingsMin = 1;
  static const servingsMax = 10;

  static const pantryCategories = <String>{
    'Мах, уураг',
    'Ногоо, жимс',
    'Сүү, өндөг',
    'Үр тариа',
  };

  static final RegExp recipeIdPattern = RegExp(r'^[a-z][a-z0-9]*$');
  static final RegExp clockTimePattern = RegExp(
    r'^([01][0-9]|2[0-3]):[0-5][0-9]$',
  );
  static final RegExp isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static const slotMeals = <String>{
    'Өглөөний цай',
    'Өдрийн хоол',
    'Оройн хоол',
    'Амттан',
    'Зууш',
  };
}

String? mogoPantryWriteError(MogoPantryItem item) {
  final name = mogoCanonicalName(item.name);
  if (name.isEmpty) {
    return 'Орцын нэрээ оруулна уу.';
  }
  if (name.length > MogoApiLimits.pantryNameMax) {
    return 'Орцын нэр хамгийн ихдээ 80 тэмдэгт байна.';
  }
  final label = item.label.trim().isEmpty ? name : item.label.trim();
  if (label.length > MogoApiLimits.pantryLabelMax) {
    return 'Орцын нэр хамгийн ихдээ 120 тэмдэгт байна.';
  }
  if (item.detail.length > MogoApiLimits.pantryNoteMax) {
    return 'Тайлбар хамгийн ихдээ 200 тэмдэгт байна.';
  }
  final body = pantryWriteBody(item);
  final amount = body['amount'];
  if (amount is! num ||
      amount < MogoApiLimits.pantryAmountMin ||
      amount > MogoApiLimits.pantryAmountMax) {
    return 'Хэмжээ 0-ээс 100000 хооронд байна.';
  }
  if (!mogoPantryUnits.contains(body['unit'])) {
    return 'Хэмжих нэгж буруу байна.';
  }
  if (!MogoApiLimits.pantryCategories.contains(body['category'])) {
    return 'Ангилал буруу байна.';
  }
  if (!mogoPantryPlaces.contains(body['place'])) {
    return 'Хадгалах газар буруу байна.';
  }
  return null;
}

String? mogoGroceryWriteError(MogoGroceryItem item) {
  final name = item.name.trim();
  if (name.isEmpty || name.length > MogoApiLimits.groceryNameMax) {
    return 'Хүнсний нэр 1-ээс 120 тэмдэгт байна.';
  }
  if (item.note.length > MogoApiLimits.groceryNoteMax) {
    return 'Тайлбар хамгийн ихдээ 200 тэмдэгт байна.';
  }
  final amount = item.amount.trim().isEmpty ? '1' : item.amount.trim();
  if (amount.length > MogoApiLimits.groceryAmountMax) {
    return 'Хэмжээ хамгийн ихдээ 40 тэмдэгт байна.';
  }
  final group = item.group.trim().isEmpty ? 'Бусад' : item.group.trim();
  if (group.length > MogoApiLimits.groceryGroupMax) {
    return 'Бүлэг хамгийн ихдээ 80 тэмдэгт байна.';
  }
  if (item.ingredientName.length > MogoApiLimits.groceryIngredientMax) {
    return 'Орцын нэр хамгийн ихдээ 80 тэмдэгт байна.';
  }
  final unit = item.unit ?? groceryUnitFromAmount(item.amount);
  if (unit != null &&
      (unit.isEmpty || unit.length > MogoApiLimits.groceryUnitMax)) {
    return 'Хэмжих нэгж буруу байна.';
  }
  return null;
}

String? mogoPreferencesWriteError(MogoPreferences preferences) {
  if (preferences.people < MogoApiLimits.servingsMin ||
      preferences.people > MogoApiLimits.servingsMax) {
    return 'Порц 1-ээс 10 хооронд байна.';
  }
  if (preferences.cuisineIndexes.length > MogoApiLimits.cuisineItemsMax) {
    return 'Дуртай гал тогоо хамгийн ихдээ 20 байна.';
  }
  for (final index in preferences.cuisineIndexes) {
    if (index < 0 || index >= mogoCuisineLabels.length) {
      return 'Гал тогооны сонголт буруу байна.';
    }
    if (mogoCuisineLabels[index].length > MogoApiLimits.cuisineMax) {
      return 'Гал тогооны нэр хамгийн ихдээ 80 тэмдэгт байна.';
    }
  }
  if (preferences.dietIndexes.length > MogoApiLimits.dietItemsMax) {
    return 'Хооллолтын дэглэм хамгийн ихдээ 20 байна.';
  }
  for (final index in preferences.dietIndexes) {
    if (index < 0 || index >= mogoDietLabels.length) {
      return 'Хооллолтын дэглэм буруу байна.';
    }
    if (mogoDietLabels[index].length > MogoApiLimits.dietMax) {
      return 'Дэглэмийн нэр хамгийн ихдээ 80 тэмдэгт байна.';
    }
  }
  if (preferences.timeIndex < 0 ||
      preferences.timeIndex >= mogoCookTimeLabels.length) {
    return 'Хоол хийх хугацаа буруу байна.';
  }
  if (preferences.avoid.length > MogoApiLimits.avoidItemsMax) {
    return 'Зайлсхийх орц хамгийн ихдээ 50 байна.';
  }
  for (final item in preferences.avoid) {
    final value = item.trim();
    if (value.isEmpty || value.length > MogoApiLimits.avoidMax) {
      return 'Зайлсхийх орц 1-ээс 80 тэмдэгт байна.';
    }
  }
  return null;
}

String? mogoFavoriteWriteError(String recipeId) {
  final id = recipeId.trim();
  if (id.isEmpty ||
      id.length > MogoApiLimits.recipeIdMax ||
      !MogoApiLimits.recipeIdPattern.hasMatch(id)) {
    return 'Жорын дугаар буруу байна.';
  }
  return null;
}

String? mogoEmailWriteError(String email) {
  final value = email.trim();
  if (value.length < MogoApiLimits.emailMin ||
      value.length > MogoApiLimits.emailMax ||
      !value.contains('@')) {
    return 'И-мэйл хаягаа зөв оруулна уу.';
  }
  return null;
}

String? mogoLoginPasswordWriteError(String password) {
  if (password.length < MogoApiLimits.loginPasswordMin) {
    return 'И-мэйл эсвэл нууц үг буруу байна.';
  }
  if (password.length > MogoApiLimits.passwordMax) {
    return 'Нууц үг хамгийн ихдээ 128 тэмдэгт байна.';
  }
  return null;
}

String? mogoRegisterPasswordWriteError(String password) {
  if (password.length < MogoApiLimits.passwordMin) {
    return 'Нууц үг хамгийн багадаа 8 тэмдэгт байна.';
  }
  if (password.length > MogoApiLimits.passwordMax) {
    return 'Нууц үг хамгийн ихдээ 128 тэмдэгт байна.';
  }
  return null;
}

String? mogoDisplayNameWriteError(String? displayName) {
  final value = displayName?.trim() ?? '';
  if (value.isEmpty) {
    return null;
  }
  if (value.length > MogoApiLimits.displayNameMax) {
    return 'Нэр хамгийн ихдээ 80 тэмдэгт байна.';
  }
  return null;
}

String? mogoMealPlanWriteError(MogoMealPlan plan) {
  if (!MogoApiLimits.isoDatePattern.hasMatch(plan.weekStart)) {
    return 'Долоо хоногийн эхлэл буруу байна.';
  }
  final counts = <String, int>{};
  for (final slot in plan.slots) {
    if (!MogoApiLimits.isoDatePattern.hasMatch(slot.date)) {
      return 'Өдрийн огноо буруу байна.';
    }
    if (!MogoApiLimits.slotMeals.contains(slot.meal)) {
      return 'Хоолны цаг буруу байна.';
    }
    if (!MogoApiLimits.clockTimePattern.hasMatch(slot.time)) {
      return 'Цаг HH:MM хэлбэртэй байна.';
    }
    if (mogoFavoriteWriteError(slot.recipeId) != null) {
      return 'Жорын дугаар буруу байна.';
    }
    if ((slot.note ?? '').length > MogoApiLimits.mealNoteMax) {
      return 'Тэмдэглэл хамгийн ихдээ 80 тэмдэгт байна.';
    }
    final next = (counts[slot.date] ?? 0) + 1;
    if (next > MogoApiLimits.mealSlotsPerDayMax) {
      return 'Нэг өдөрт хамгийн ихдээ 8 хоол байна.';
    }
    counts[slot.date] = next;
  }
  return null;
}

String mogoDeadLetterLabel(Map<String, Object?> entry) {
  final payload = entry['payload'];
  if (payload is Map) {
    for (final key in <String>['label', 'name', 'recipeId', 'id']) {
      final value = payload[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
  }
  return '${entry['type'] ?? 'өөрчлөлт'}';
}
