import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// In-memory stand-in for the NestJS routes used by the Flutter client.
class FakeMogoBackend {
  FakeMogoBackend();

  static const defaultUserId = '11111111-1111-4111-8111-111111111111';
  static const userId = defaultUserId;
  static const userBId = '33333333-3333-4333-8333-333333333333';

  String email = 'cook@mogo.test';
  String password = 'password1';
  String accessToken = 'access-1';
  String refreshToken = 'refresh-1';
  bool expireNextAuthorized = false;
  bool failRefresh = false;
  bool refreshOffline = false;
  int refreshStatus = 200;
  bool offline = false;
  int refreshCalls = 0;
  int authorizedCalls = 0;
  int delayMs = 0;
  final Set<String> rejectPantryNames = <String>{};
  String accountId = FakeMogoBackend.defaultUserId;

  final Set<String> favorites = <String>{};
  final List<Map<String, Object?>> grocery = <Map<String, Object?>>[];
  final List<Map<String, Object?>> pantry = <Map<String, Object?>>[];
  Map<String, Object?> preferences = <String, Object?>{
    'cuisines': <String>[],
    'diets': <String>[],
    'avoid': <String>[],
    'cookTime': null,
    'servings': 2,
  };
  Map<String, Object?> mealPlan = <String, Object?>{
    'weekStart': '2026-12-28',
    'days': <Map<String, Object?>>[
      for (var i = 0; i < 7; i++)
        <String, Object?>{
          'date': '2026-12-${(28 + i).toString().padLeft(2, '0')}',
          'slots': <Object?>[],
        },
    ],
  };

  int _ids = 1;

  http.Client get client => MockClient(handle);

  Future<http.Response> handle(http.Request request) async {
    if (offline) {
      throw http.ClientException('offline', request.url);
    }
    final path = request.url.path;
    final method = request.method;

    if (path == '/v1/auth/register' && method == 'POST') {
      return _session(201);
    }
    if (path == '/v1/auth/login' && method == 'POST') {
      final body = _body(request);
      if (body['email'] != email || body['password'] != password) {
        return _error(
          401,
          'invalid_credentials',
          'Email or password is incorrect.',
        );
      }
      return _session(200);
    }
    if (path == '/v1/auth/refresh' && method == 'POST') {
      refreshCalls++;
      if (refreshOffline) {
        throw http.ClientException('offline', request.url);
      }
      if (refreshStatus >= 500) {
        return _error(refreshStatus, 'internal_error', 'Refresh failed.');
      }
      final body = _body(request);
      if (failRefresh || body['refreshToken'] != refreshToken) {
        return _error(401, 'invalid_refresh', 'Refresh token is invalid.');
      }
      accessToken = 'access-2';
      refreshToken = 'refresh-2';
      return _json(200, _tokens());
    }
    if (path == '/v1/auth/logout' && method == 'POST') {
      return http.Response('', 204);
    }

    final auth = request.headers['Authorization'];
    if (auth != 'Bearer $accessToken') {
      authorizedCalls++;
      return _error(401, 'unauthorized', 'Authentication is required.');
    }
    if (expireNextAuthorized) {
      expireNextAuthorized = false;
      authorizedCalls++;
      return _error(401, 'unauthorized', 'Authentication is required.');
    }
    authorizedCalls++;
    if (delayMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: delayMs));
    }

    if (path == '/v1/users/me' && method == 'GET') {
      return _json(200, _user());
    }
    if (path == '/v1/users/me' && method == 'DELETE') {
      return http.Response('', 204);
    }
    if (path == '/v1/favorites' && method == 'GET') {
      final items = <Map<String, Object?>>[
        for (final id in favorites)
          <String, Object?>{'id': id, 'favorite': true},
      ];
      return _json(200, <String, Object?>{
        'items': items,
        'page': 1,
        'limit': 50,
        'total': items.length,
      });
    }
    if (path.startsWith('/v1/favorites/') && method == 'PUT') {
      favorites.add(path.split('/').last);
      return _json(200, <String, Object?>{
        'id': path.split('/').last,
        'favorite': true,
      });
    }
    if (path.startsWith('/v1/favorites/') && method == 'DELETE') {
      favorites.remove(path.split('/').last);
      return http.Response('', 204);
    }
    if (path == '/v1/grocery-items' && method == 'GET') {
      return _json(200, grocery);
    }
    if (path == '/v1/grocery-items' && method == 'POST') {
      final body = _body(request);
      final duplicate = grocery.any(
        (item) =>
            item['origin'] == 'manual' &&
            item['ingredientName'] == body['ingredientName'] &&
            item['unit'] == body['unit'],
      );
      if (duplicate) {
        return _error(
          409,
          'conflict',
          'The request conflicts with stored state.',
        );
      }
      final row = <String, Object?>{
        'id': _uuid(),
        'name': body['name'],
        'note': body['note'] ?? '',
        'amount': body['amount'],
        'checked': body['checked'] ?? false,
        'group': body['group'],
        'ingredientName': body['ingredientName'],
        'recipeId': body['recipeId'],
        'unit': body['unit'],
        'origin': 'manual',
        'planWeek': null,
      };
      grocery.add(row);
      return _json(201, row);
    }
    if (path.startsWith('/v1/grocery-items/') && method == 'PATCH') {
      final id = path.split('/').last;
      final body = _body(request);
      final row = grocery.firstWhere((item) => item['id'] == id);
      row.addAll(body);
      return _json(200, row);
    }
    if (path.startsWith('/v1/grocery-items/') && method == 'DELETE') {
      grocery.removeWhere((item) => item['id'] == path.split('/').last);
      return http.Response('', 204);
    }
    if (path == '/v1/pantry-items' && method == 'GET') {
      return _json(200, pantry);
    }
    if (path == '/v1/pantry-items' && method == 'POST') {
      final body = _body(request);
      final name = '${body['name'] ?? ''}';
      if (name.isEmpty ||
          name.length > 80 ||
          rejectPantryNames.contains(name)) {
        return _error(400, 'validation_error', 'Pantry name is invalid.');
      }
      final row = <String, Object?>{
        'id': _uuid(),
        'name': body['name'],
        'label': body['label'],
        'amount': body['amount'],
        'unit': body['unit'],
        'note': body['note'] ?? '',
        'category': body['category'],
        'place': body['place'],
        'expiresAt': body['expiresAt'],
      };
      pantry.add(row);
      return _json(201, row);
    }
    if (path.startsWith('/v1/pantry-items/') && method == 'DELETE') {
      pantry.removeWhere((item) => item['id'] == path.split('/').last);
      return http.Response('', 204);
    }
    if (path == '/v1/preferences' && method == 'GET') {
      return _json(200, preferences);
    }
    if (path == '/v1/preferences' && method == 'PUT') {
      preferences = _body(request);
      return _json(200, preferences);
    }
    if (path.startsWith('/v1/meal-plans/') && method == 'GET') {
      return _json(200, mealPlan);
    }
    if (path.startsWith('/v1/meal-plans/') && method == 'PUT') {
      final body = _body(request);
      final days = body['days'];
      mealPlan = <String, Object?>{
        'weekStart': path.split('/').last,
        'days': <Map<String, Object?>>[
          if (days is List)
            for (final day in days)
              if (day is Map)
                <String, Object?>{
                  'date': day['date'],
                  'slots': <Map<String, Object?>>[
                    if (day['slots'] is List)
                      for (final slot in day['slots'] as List)
                        if (slot is Map)
                          <String, Object?>{
                            'id': slot['id'] ?? _uuid(),
                            'date': slot['date'],
                            'meal': slot['meal'],
                            'time': slot['time'],
                            'recipeId': slot['recipeId'],
                            if (slot['note'] != null) 'note': slot['note'],
                          },
                  ],
                },
        ],
      };
      return _json(200, mealPlan);
    }
    return _error(404, 'not_found', 'Missing fake route $method $path');
  }

  http.Response _session(int status) {
    return _json(status, <String, Object?>{
      'tokens': _tokens(),
      'user': _user(),
    });
  }

  Map<String, Object?> _tokens() {
    return <String, Object?>{
      'tokenType': 'Bearer',
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'expiresIn': 900,
      'refreshExpiresIn': 2592000,
    };
  }

  Map<String, Object?> _user() {
    return <String, Object?>{
      'id': accountId,
      'email': email,
      'displayName': 'Тогооч',
      'locale': 'mn',
      'premium': <String, Object?>{
        'active': false,
        'plan': null,
        'paidUntil': null,
      },
      'createdAt': '2026-12-01T00:00:00.000Z',
    };
  }

  Map<String, Object?> _body(http.Request request) {
    if (request.body.isEmpty) {
      return <String, Object?>{};
    }
    final decoded = jsonDecode(request.body);
    return (decoded as Map).map(
      (key, value) => MapEntry(key.toString(), value),
    );
  }

  http.Response _json(int status, Object body) {
    return http.Response(
      jsonEncode(body),
      status,
      headers: <String, String>{'content-type': 'application/json'},
    );
  }

  http.Response _error(int status, String code, String message) {
    return _json(status, <String, Object?>{
      'error': <String, Object?>{'code': code, 'message': message},
    });
  }

  String _uuid() {
    final n = _ids++;
    return '22222222-2222-4222-8222-${n.toString().padLeft(12, '0')}';
  }
}
