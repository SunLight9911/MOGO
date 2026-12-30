import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access token stays in memory. Refresh token is persisted.
abstract class MogoTokenStore {
  String? get accessToken;

  Future<String?> readRefreshToken();

  Future<void> save({
    required String accessToken,
    required String refreshToken,
  });

  Future<void> setAccessToken(String? accessToken);

  Future<void> clear();
}

/// In-memory store for tests and for platforms without secure storage.
class MogoMemoryTokenStore implements MogoTokenStore {
  String? _accessToken;
  String? _refreshToken;

  @override
  String? get accessToken => _accessToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
  }

  @override
  Future<void> setAccessToken(String? accessToken) async {
    _accessToken = accessToken;
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
  }
}

/// Refresh token in [FlutterSecureStorage]. Access token stays in memory.
class MogoSecureTokenStore implements MogoTokenStore {
  MogoSecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const refreshKey = 'mogo.refresh_token';

  final FlutterSecureStorage _storage;
  String? _accessToken;

  @override
  String? get accessToken => _accessToken;

  @override
  Future<String?> readRefreshToken() {
    return _storage.read(key: refreshKey);
  }

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    await _storage.write(key: refreshKey, value: refreshToken);
  }

  @override
  Future<void> setAccessToken(String? accessToken) async {
    _accessToken = accessToken;
  }

  @override
  Future<void> clear() async {
    _accessToken = null;
    await _storage.delete(key: refreshKey);
  }
}
