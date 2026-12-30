import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One persisted sync operation for a signed-in user.
class MogoSyncOp {
  const MogoSyncOp({
    required this.id,
    required this.type,
    required this.payload,
  });

  final String id;
  final String type;
  final Map<String, Object?> payload;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'type': type,
    'payload': payload,
  };

  factory MogoSyncOp.fromJson(Map<String, Object?> json) {
    final payload = json['payload'];
    return MogoSyncOp(
      id: '${json['id']}',
      type: '${json['type']}',
      payload: payload is Map
          ? payload.map((key, value) => MapEntry(key.toString(), value))
          : <String, Object?>{},
    );
  }
}

/// Ordered per-user queue stored in shared preferences.
class MogoSyncQueue {
  MogoSyncQueue(this._prefs, this.userId);

  final SharedPreferences _prefs;
  final String userId;

  String get key => 'mogo.ops.user:$userId';

  List<MogoSyncOp> load() {
    final raw = _prefs.getString(key);
    if (raw == null) {
      return <MogoSyncOp>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <MogoSyncOp>[];
      }
      return <MogoSyncOp>[
        for (final item in decoded)
          if (item is Map)
            MogoSyncOp.fromJson(
              item.map((key, value) => MapEntry(key.toString(), value)),
            ),
      ];
    } catch (_) {
      return <MogoSyncOp>[];
    }
  }

  Future<void> save(List<MogoSyncOp> ops) async {
    await _prefs.setString(
      key,
      jsonEncode(<Object?>[for (final op in ops) op.toJson()]),
    );
  }

  Future<void> enqueue(MogoSyncOp op) async {
    final ops = load()..add(op);
    await save(ops);
  }
}
