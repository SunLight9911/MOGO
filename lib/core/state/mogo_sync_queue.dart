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

  /// Removes one acknowledged operation from the latest stored queue.
  Future<void> remove(String opId) async {
    await save(<MogoSyncOp>[
      for (final op in load())
        if (op.id != opId) op,
    ]);
  }

  Future<void> rewriteIds(
    String from,
    String to, {
    required Set<String> types,
  }) async {
    await save(<MogoSyncOp>[
      for (final op in load())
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
}

/// Persisted client id to server id map for one signed-in user.
class MogoIdMap {
  MogoIdMap(this._prefs, this.userId);

  final SharedPreferences _prefs;
  final String userId;

  String get key => 'mogo.ids.user:$userId';

  Map<String, String> load() {
    final raw = _prefs.getString(key);
    if (raw == null) {
      return <String, String>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return <String, String>{};
      }
      return <String, String>{
        for (final entry in decoded.entries)
          if (entry.value is String)
            entry.key.toString(): entry.value as String,
      };
    } catch (_) {
      return <String, String>{};
    }
  }

  String resolve(String id) => load()[id] ?? id;

  Future<void> put(String clientId, String serverId) async {
    final next = load()..[clientId] = serverId;
    await _prefs.setString(key, jsonEncode(next));
  }
}

/// Operations dropped because the server rejected them permanently.
class MogoDeadLetter {
  MogoDeadLetter(this._prefs, this.userId);

  final SharedPreferences _prefs;
  final String userId;

  String get key => 'mogo.dead.user:$userId';

  List<Map<String, Object?>> load() {
    final raw = _prefs.getString(key);
    if (raw == null) {
      return <Map<String, Object?>>[];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <Map<String, Object?>>[];
      }
      return <Map<String, Object?>>[
        for (final item in decoded)
          if (item is Map)
            item.map((key, value) => MapEntry(key.toString(), value)),
      ];
    } catch (_) {
      return <Map<String, Object?>>[];
    }
  }

  Future<void> add(MogoSyncOp op, {required int? statusCode}) async {
    final next = load()
      ..add(<String, Object?>{
        'id': op.id,
        'type': op.type,
        'statusCode': statusCode,
        'payload': op.payload,
      });
    await _prefs.setString(key, jsonEncode(next));
  }

  Future<void> clear() async {
    await _prefs.remove(key);
  }
}
