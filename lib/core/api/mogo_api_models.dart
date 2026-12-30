/// JSON bodies that match `api/openapi.yaml`. Extra keys are ignored.
library;

class MogoTokenPair {
  const MogoTokenPair({
    required this.tokenType,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.refreshExpiresIn,
  });

  final String tokenType;
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final int refreshExpiresIn;

  factory MogoTokenPair.fromJson(Map<String, Object?> json) {
    return MogoTokenPair(
      tokenType: _string(json['tokenType']) ?? 'Bearer',
      accessToken: _requireString(json['accessToken'], 'accessToken'),
      refreshToken: _requireString(json['refreshToken'], 'refreshToken'),
      expiresIn: _requireInt(json['expiresIn'], 'expiresIn'),
      refreshExpiresIn: _requireInt(
        json['refreshExpiresIn'],
        'refreshExpiresIn',
      ),
    );
  }
}

class MogoPremiumStatus {
  const MogoPremiumStatus({required this.active, this.plan, this.paidUntil});

  final bool active;
  final String? plan;
  final String? paidUntil;

  factory MogoPremiumStatus.fromJson(Map<String, Object?> json) {
    return MogoPremiumStatus(
      active: json['active'] == true,
      plan: json['plan'] as String?,
      paidUntil: json['paidUntil'] as String?,
    );
  }
}

class MogoUser {
  const MogoUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.locale,
    required this.premium,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String? displayName;
  final String locale;
  final MogoPremiumStatus premium;
  final String createdAt;

  factory MogoUser.fromJson(Map<String, Object?> json) {
    final premium = json['premium'];
    return MogoUser(
      id: _requireString(json['id'], 'id'),
      email: _requireString(json['email'], 'email'),
      displayName: json['displayName'] as String?,
      locale: _string(json['locale']) ?? 'mn',
      premium: premium is Map
          ? MogoPremiumStatus.fromJson(_map(premium))
          : const MogoPremiumStatus(active: false),
      createdAt: _string(json['createdAt']) ?? '',
    );
  }
}

class MogoAuthSession {
  const MogoAuthSession({required this.tokens, required this.user});

  final MogoTokenPair tokens;
  final MogoUser user;

  factory MogoAuthSession.fromJson(Map<String, Object?> json) {
    final tokens = json['tokens'];
    final user = json['user'];
    if (tokens is! Map || user is! Map) {
      throw const FormatException('AuthSession is missing tokens or user.');
    }
    return MogoAuthSession(
      tokens: MogoTokenPair.fromJson(_map(tokens)),
      user: MogoUser.fromJson(_map(user)),
    );
  }
}

class MogoRemoteGroceryItem {
  const MogoRemoteGroceryItem({
    required this.id,
    required this.name,
    required this.note,
    required this.amount,
    required this.checked,
    required this.group,
    required this.origin,
    this.ingredientName,
    this.recipeId,
    this.unit,
    this.planWeek,
  });

  final String id;
  final String name;
  final String note;
  final String amount;
  final bool checked;
  final String group;
  final String origin;
  final String? ingredientName;
  final String? recipeId;
  final String? unit;
  final String? planWeek;

  factory MogoRemoteGroceryItem.fromJson(Map<String, Object?> json) {
    return MogoRemoteGroceryItem(
      id: _requireString(json['id'], 'id'),
      name: _requireString(json['name'], 'name'),
      note: _string(json['note']) ?? '',
      amount: _requireString(json['amount'], 'amount'),
      checked: json['checked'] == true,
      group: _requireString(json['group'], 'group'),
      origin: _string(json['origin']) ?? 'manual',
      ingredientName: json['ingredientName'] as String?,
      recipeId: json['recipeId'] as String?,
      unit: json['unit'] as String?,
      planWeek: json['planWeek'] as String?,
    );
  }
}

class MogoRemotePantryItem {
  const MogoRemotePantryItem({
    required this.id,
    required this.name,
    required this.label,
    required this.amount,
    required this.unit,
    required this.note,
    required this.category,
    required this.place,
    this.expiresAt,
  });

  final String id;
  final String name;
  final String label;
  final double amount;
  final String unit;
  final String note;
  final String category;
  final String place;
  final String? expiresAt;

  factory MogoRemotePantryItem.fromJson(Map<String, Object?> json) {
    return MogoRemotePantryItem(
      id: _requireString(json['id'], 'id'),
      name: _requireString(json['name'], 'name'),
      label: _requireString(json['label'], 'label'),
      amount: _requireNum(json['amount'], 'amount').toDouble(),
      unit: _requireString(json['unit'], 'unit'),
      note: _string(json['note']) ?? '',
      category: _requireString(json['category'], 'category'),
      place: _requireString(json['place'], 'place'),
      expiresAt: json['expiresAt'] as String?,
    );
  }
}

class MogoRemotePreferences {
  const MogoRemotePreferences({
    required this.cuisines,
    required this.diets,
    required this.avoid,
    required this.cookTime,
    required this.servings,
  });

  final List<String> cuisines;
  final List<String> diets;
  final List<String> avoid;
  final String? cookTime;
  final int servings;

  factory MogoRemotePreferences.fromJson(Map<String, Object?> json) {
    return MogoRemotePreferences(
      cuisines: _stringList(json['cuisines']),
      diets: _stringList(json['diets']),
      avoid: _stringList(json['avoid']),
      cookTime: json['cookTime'] as String?,
      servings: json['servings'] is int ? json['servings']! as int : 2,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'cuisines': cuisines,
      'diets': diets,
      'avoid': avoid,
      'cookTime': cookTime,
      'servings': servings,
    };
  }
}

class MogoRemoteMealSlot {
  const MogoRemoteMealSlot({
    required this.id,
    required this.date,
    required this.meal,
    required this.time,
    required this.recipeId,
    this.note,
  });

  final String id;
  final String date;
  final String meal;
  final String time;
  final String recipeId;
  final String? note;

  factory MogoRemoteMealSlot.fromJson(Map<String, Object?> json) {
    return MogoRemoteMealSlot(
      id: _requireString(json['id'], 'id'),
      date: _requireString(json['date'], 'date'),
      meal: _requireString(json['meal'], 'meal'),
      time: _requireString(json['time'], 'time'),
      recipeId: _requireString(json['recipeId'], 'recipeId'),
      note: json['note'] as String?,
    );
  }
}

class MogoRemoteMealPlan {
  const MogoRemoteMealPlan({required this.weekStart, required this.days});

  final String weekStart;
  final List<MogoRemoteMealPlanDay> days;

  factory MogoRemoteMealPlan.fromJson(Map<String, Object?> json) {
    final days = json['days'];
    return MogoRemoteMealPlan(
      weekStart: _requireString(json['weekStart'], 'weekStart'),
      days: <MogoRemoteMealPlanDay>[
        if (days is List)
          for (final day in days)
            if (day is Map) MogoRemoteMealPlanDay.fromJson(_map(day)),
      ],
    );
  }
}

class MogoRemoteMealPlanDay {
  const MogoRemoteMealPlanDay({required this.date, required this.slots});

  final String date;
  final List<MogoRemoteMealSlot> slots;

  factory MogoRemoteMealPlanDay.fromJson(Map<String, Object?> json) {
    final slots = json['slots'];
    return MogoRemoteMealPlanDay(
      date: _requireString(json['date'], 'date'),
      slots: <MogoRemoteMealSlot>[
        if (slots is List)
          for (final slot in slots)
            if (slot is Map) MogoRemoteMealSlot.fromJson(_map(slot)),
      ],
    );
  }
}

class MogoRecipePage {
  const MogoRecipePage({
    required this.ids,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<String> ids;
  final int page;
  final int limit;
  final int total;

  factory MogoRecipePage.fromJson(Map<String, Object?> json) {
    final items = json['items'];
    return MogoRecipePage(
      ids: <String>[
        if (items is List)
          for (final item in items)
            if (item is Map && item['id'] is String) item['id']! as String,
      ],
      page: json['page'] is int ? json['page']! as int : 1,
      limit: json['limit'] is int ? json['limit']! as int : 20,
      total: json['total'] is int ? json['total']! as int : 0,
    );
  }
}

Map<String, Object?> mogoJsonMap(Object? raw) {
  if (raw is Map<String, Object?>) {
    return raw;
  }
  if (raw is Map) {
    return raw.map((key, value) => MapEntry(key.toString(), value));
  }
  throw const FormatException('Expected a JSON object.');
}

Map<String, Object?> _map(Map<dynamic, dynamic> raw) => mogoJsonMap(raw);

String? _string(Object? value) => value is String ? value : null;

String _requireString(Object? value, String field) {
  if (value is String && value.isNotEmpty) {
    return value;
  }
  throw FormatException('Missing $field.');
}

int _requireInt(Object? value, String field) {
  if (value is int) {
    return value;
  }
  throw FormatException('Missing $field.');
}

num _requireNum(Object? value, String field) {
  if (value is num) {
    return value;
  }
  throw FormatException('Missing $field.');
}

List<String> _stringList(Object? value) {
  if (value is! List) {
    return const <String>[];
  }
  return <String>[
    for (final item in value)
      if (item is String) item,
  ];
}
