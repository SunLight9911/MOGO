import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'mogo_api_config.dart';
import 'mogo_api_exception.dart';
import 'mogo_api_models.dart';
import 'mogo_token_store.dart';

/// HTTP client for the NestJS API described in `api/openapi.yaml`.
///
/// Access tokens are sent as `Authorization: Bearer`. A 401 triggers one
/// refresh and a single retry. Only a 401 `invalid_refresh` ends the session.
class MogoApiClient {
  MogoApiClient({
    required String baseUrl,
    required this.tokens,
    http.Client? httpClient,
    this.onSessionExpired,
    this.timeout = const Duration(seconds: 15),
  }) : baseUrl = MogoApiConfig.normalize(baseUrl),
       _http = httpClient ?? http.Client();

  final String baseUrl;
  final MogoTokenStore tokens;
  final void Function()? onSessionExpired;
  final Duration timeout;
  final http.Client _http;

  Future<bool>? _refreshing;
  int _sessionGeneration = 0;
  bool _expiryNotified = false;

  void beginSession() {
    _expiryNotified = false;
  }

  /// Drops any in-flight refresh result so a late response cannot restore
  /// tokens after logout.
  void endSession() {
    _sessionGeneration++;
  }

  /// Single-flight refresh used by restore and by 401 retries.
  Future<bool> refreshSession() => _refreshOnce();

  Uri uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalized').replace(queryParameters: query);
  }

  Future<MogoAuthSession> register({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final body = <String, Object?>{
      'email': email,
      'password': password,
      if (displayName != null && displayName.trim().isNotEmpty)
        'displayName': displayName.trim(),
    };
    final json = await sendJson(
      method: 'POST',
      path: '/v1/auth/register',
      body: body,
      auth: false,
    );
    return _parse(json, MogoAuthSession.fromJson);
  }

  Future<MogoAuthSession> login({
    required String email,
    required String password,
  }) async {
    final json = await sendJson(
      method: 'POST',
      path: '/v1/auth/login',
      body: <String, Object?>{'email': email, 'password': password},
      auth: false,
    );
    return _parse(json, MogoAuthSession.fromJson);
  }

  Future<MogoTokenPair> refresh(String refreshToken) async {
    final json = await sendJson(
      method: 'POST',
      path: '/v1/auth/refresh',
      body: <String, Object?>{'refreshToken': refreshToken},
      auth: false,
      retryOnUnauthorized: false,
    );
    return _parse(json, MogoTokenPair.fromJson);
  }

  Future<void> logout(String refreshToken) async {
    await send(
      method: 'POST',
      path: '/v1/auth/logout',
      body: <String, Object?>{'refreshToken': refreshToken},
      auth: false,
      retryOnUnauthorized: false,
    );
  }

  Future<MogoUser> getCurrentUser() async {
    final json = await sendJson(method: 'GET', path: '/v1/users/me');
    return _parse(json, MogoUser.fromJson);
  }

  Future<void> deleteCurrentUser() async {
    await send(method: 'DELETE', path: '/v1/users/me');
  }

  Future<Set<String>> listFavoriteIds() async {
    final ids = <String>{};
    var page = 1;
    var total = 0;
    do {
      final json = await sendJson(
        method: 'GET',
        path: '/v1/favorites',
        query: <String, String>{'page': '$page', 'limit': '50'},
      );
      final parsed = MogoRecipePage.fromJson(mogoJsonMap(json));
      ids.addAll(parsed.ids);
      total = parsed.total;
      page++;
      if (parsed.ids.isEmpty) {
        break;
      }
    } while (ids.length < total);
    return ids;
  }

  Future<void> addFavorite(String recipeId) async {
    await send(method: 'PUT', path: '/v1/favorites/$recipeId');
  }

  Future<void> removeFavorite(String recipeId) async {
    await send(method: 'DELETE', path: '/v1/favorites/$recipeId');
  }

  Future<MogoRemoteMealPlan> getMealPlan(String weekStart) async {
    final json = await sendJson(
      method: 'GET',
      path: '/v1/meal-plans/$weekStart',
    );
    return MogoRemoteMealPlan.fromJson(mogoJsonMap(json));
  }

  Future<MogoRemoteMealPlan> replaceMealPlan(
    String weekStart,
    Map<String, Object?> body,
  ) async {
    final json = await sendJson(
      method: 'PUT',
      path: '/v1/meal-plans/$weekStart',
      body: body,
    );
    return MogoRemoteMealPlan.fromJson(mogoJsonMap(json));
  }

  Future<List<MogoRemoteGroceryItem>> listGroceryItems() async {
    final json = await sendJson(method: 'GET', path: '/v1/grocery-items');
    return _list(json, MogoRemoteGroceryItem.fromJson);
  }

  Future<MogoRemoteGroceryItem> createGroceryItem(
    Map<String, Object?> body,
  ) async {
    final json = await sendJson(
      method: 'POST',
      path: '/v1/grocery-items',
      body: body,
    );
    return MogoRemoteGroceryItem.fromJson(mogoJsonMap(json));
  }

  Future<MogoRemoteGroceryItem> updateGroceryItem(
    String itemId,
    Map<String, Object?> body,
  ) async {
    final json = await sendJson(
      method: 'PATCH',
      path: '/v1/grocery-items/$itemId',
      body: body,
    );
    return MogoRemoteGroceryItem.fromJson(mogoJsonMap(json));
  }

  Future<void> deleteGroceryItem(String itemId) async {
    await send(method: 'DELETE', path: '/v1/grocery-items/$itemId');
  }

  Future<List<MogoRemotePantryItem>> listPantryItems() async {
    final json = await sendJson(method: 'GET', path: '/v1/pantry-items');
    return _list(json, MogoRemotePantryItem.fromJson);
  }

  Future<MogoRemotePantryItem> createPantryItem(
    Map<String, Object?> body,
  ) async {
    final json = await sendJson(
      method: 'POST',
      path: '/v1/pantry-items',
      body: body,
    );
    return MogoRemotePantryItem.fromJson(mogoJsonMap(json));
  }

  Future<MogoRemotePantryItem> updatePantryItem(
    String itemId,
    Map<String, Object?> body,
  ) async {
    final json = await sendJson(
      method: 'PATCH',
      path: '/v1/pantry-items/$itemId',
      body: body,
    );
    return MogoRemotePantryItem.fromJson(mogoJsonMap(json));
  }

  Future<void> deletePantryItem(String itemId) async {
    await send(method: 'DELETE', path: '/v1/pantry-items/$itemId');
  }

  Future<MogoRemotePreferences> getPreferences() async {
    final json = await sendJson(method: 'GET', path: '/v1/preferences');
    return MogoRemotePreferences.fromJson(mogoJsonMap(json));
  }

  Future<MogoRemotePreferences> replacePreferences(
    MogoRemotePreferences preferences,
  ) async {
    final json = await sendJson(
      method: 'PUT',
      path: '/v1/preferences',
      body: preferences.toJson(),
    );
    return MogoRemotePreferences.fromJson(mogoJsonMap(json));
  }

  Future<Object?> sendJson({
    required String method,
    required String path,
    Map<String, String>? query,
    Object? body,
    bool auth = true,
    bool retryOnUnauthorized = true,
  }) async {
    final response = await send(
      method: method,
      path: path,
      query: query,
      body: body,
      auth: auth,
      retryOnUnauthorized: retryOnUnauthorized,
    );
    if (response.body.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(response.body);
    } on FormatException catch (error) {
      throw MogoApiException(message: error.message);
    }
  }

  Future<http.Response> send({
    required String method,
    required String path,
    Map<String, String>? query,
    Object? body,
    bool auth = true,
    bool retryOnUnauthorized = true,
  }) async {
    final response = await _dispatch(
      method: method,
      path: path,
      query: query,
      body: body,
      auth: auth,
    );
    if (response.statusCode == 401 && auth && retryOnUnauthorized) {
      final refreshed = await _refreshOnce();
      if (!refreshed) {
        endSession();
        await tokens.clear();
        if (!_expiryNotified) {
          _expiryNotified = true;
          onSessionExpired?.call();
        }
        throw MogoApiException.http(
          statusCode: 401,
          code: 'invalid_refresh',
          message: _errorMessage(response.body),
        );
      }
      final retry = await _dispatch(
        method: method,
        path: path,
        query: query,
        body: body,
        auth: auth,
      );
      return _ensureSuccess(retry);
    }
    return _ensureSuccess(response);
  }

  Future<http.Response> _dispatch({
    required String method,
    required String path,
    Map<String, String>? query,
    Object? body,
    required bool auth,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    final access = tokens.accessToken;
    if (auth && access != null && access.isNotEmpty) {
      headers['Authorization'] = 'Bearer $access';
    }
    final request = http.Request(method, uri(path, query))
      ..headers.addAll(headers);
    if (body != null) {
      request.body = jsonEncode(body);
    }
    try {
      final streamed = await _http.send(request).timeout(timeout);
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw MogoApiException.offline('timeout');
    } on http.ClientException {
      throw MogoApiException.offline();
    } on MogoApiException {
      rethrow;
    } catch (error) {
      throw MogoApiException.offline(error.toString());
    }
  }

  Future<bool> _refreshOnce() {
    final pending = _refreshing;
    if (pending != null) {
      return pending;
    }
    final future = _refresh();
    _refreshing = future;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) {
        _refreshing = null;
      }
    });
  }

  Future<bool> _refresh() async {
    final generation = _sessionGeneration;
    final refreshToken = await tokens.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return false;
    }
    try {
      final pair = await refresh(refreshToken);
      if (generation != _sessionGeneration) {
        return false;
      }
      await tokens.save(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
      );
      return true;
    } on MogoApiException catch (error) {
      if (error.statusCode == 401) {
        return false;
      }
      rethrow;
    } on FormatException catch (error) {
      throw MogoApiException(message: error.message);
    }
  }

  http.Response _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }
    throw MogoApiException.http(
      statusCode: response.statusCode,
      code: _errorCode(response.body),
      message: _errorMessage(response.body),
    );
  }

  void close() {
    _http.close();
  }
}

T _parse<T>(Object? json, T Function(Map<String, Object?>) parse) {
  try {
    return parse(mogoJsonMap(json));
  } on FormatException catch (error) {
    throw MogoApiException(message: error.message);
  }
}

List<T> _list<T>(Object? json, T Function(Map<String, Object?>) parse) {
  if (json is! List) {
    throw const FormatException('Expected a JSON array.');
  }
  return <T>[
    for (final item in json)
      if (item is Map) parse(mogoJsonMap(item)),
  ];
}

String? _errorCode(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['error'] is Map) {
      final code = (decoded['error'] as Map)['code'];
      return code is String ? code : null;
    }
  } catch (_) {}
  return null;
}

String? _errorMessage(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['error'] is Map) {
      final message = (decoded['error'] as Map)['message'];
      return message is String ? message : null;
    }
  } catch (_) {}
  return null;
}
