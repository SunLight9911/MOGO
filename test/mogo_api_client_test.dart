import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mogo/core/api/mogo_api_client.dart';
import 'package:mogo/core/api/mogo_api_exception.dart';
import 'package:mogo/core/api/mogo_token_store.dart';

import 'support/fake_mogo_backend.dart';

void main() {
  late FakeMogoBackend backend;
  late MogoMemoryTokenStore tokens;
  late MogoApiClient client;
  var expired = 0;

  setUp(() {
    backend = FakeMogoBackend();
    tokens = MogoMemoryTokenStore();
    expired = 0;
    client = MogoApiClient(
      baseUrl: 'http://mogo.test',
      tokens: tokens,
      httpClient: backend.client,
      onSessionExpired: () => expired++,
    );
  });

  tearDown(() => client.close());

  test('login stores the token pair from AuthSession', () async {
    final session = await client.login(
      email: backend.email,
      password: backend.password,
    );
    expect(session.user.email, backend.email);
    expect(session.tokens.accessToken, 'access-1');
    expect(session.tokens.refreshToken, 'refresh-1');
  });

  test('authorized GET succeeds with a bearer token', () async {
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    final user = await client.getCurrentUser();
    expect(user.id, FakeMogoBackend.userId);
  });

  test('401 refreshes once and retries the original call', () async {
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    backend.expireNextAuthorized = true;
    final user = await client.getCurrentUser();
    expect(user.email, backend.email);
    expect(backend.refreshCalls, 1);
    expect(tokens.accessToken, 'access-2');
    expect(await tokens.readRefreshToken(), 'refresh-2');
    expect(expired, 0);
  });

  test('401 invalid refresh logs the session out', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'refresh-1');
    backend.failRefresh = true;
    await expectLater(
      client.getCurrentUser(),
      throwsA(isA<MogoApiException>()),
    );
    expect(tokens.accessToken, isNull);
    expect(await tokens.readRefreshToken(), isNull);
    expect(expired, 1);
  });

  test('concurrent invalid refresh notifies session expiry once', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'refresh-1');
    backend.failRefresh = true;
    final results = await Future.wait(<Future<Object?>>[
      client.getCurrentUser().then<Object?>((_) => null, onError: (e) => e),
      client.listFavoriteIds().then<Object?>((_) => null, onError: (e) => e),
      client.listGroceryItems().then<Object?>((_) => null, onError: (e) => e),
    ]);
    expect(results, everyElement(isA<MogoApiException>()));
    expect(expired, 1);
    expect(await tokens.readRefreshToken(), isNull);
  });

  test('network error during refresh keeps the session', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'refresh-1');
    backend.expireNextAuthorized = true;
    backend.refreshOffline = true;
    await expectLater(
      client.getCurrentUser(),
      throwsA(
        isA<MogoApiException>().having(
          (error) => error.offline,
          'offline',
          true,
        ),
      ),
    );
    expect(tokens.accessToken, 'stale');
    expect(await tokens.readRefreshToken(), 'refresh-1');
    expect(expired, 0);
  });

  test('5xx during refresh keeps the session', () async {
    await tokens.save(accessToken: 'stale', refreshToken: 'refresh-1');
    backend.expireNextAuthorized = true;
    backend.refreshStatus = 503;
    await expectLater(
      client.getCurrentUser(),
      throwsA(
        isA<MogoApiException>().having(
          (error) => error.statusCode,
          'status',
          503,
        ),
      ),
    );
    expect(await tokens.readRefreshToken(), 'refresh-1');
    expect(expired, 0);
  });

  test('invalid JSON becomes an API exception', () async {
    final failing = MogoApiClient(
      baseUrl: 'http://mogo.test',
      tokens: tokens,
      httpClient: MockClient((request) async => http.Response('{', 200)),
    );
    addTearDown(failing.close);
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    await expectLater(
      failing.getCurrentUser(),
      throwsA(isA<MogoApiException>()),
    );
  });

  test('network errors become offline failures', () async {
    backend.offline = true;
    await expectLater(
      client.login(email: backend.email, password: backend.password),
      throwsA(
        isA<MogoApiException>().having(
          (error) => error.offline,
          'offline',
          true,
        ),
      ),
    );
  });

  test('register posts email and password', () async {
    final session = await client.register(
      email: 'shine@mogo.test',
      password: 'password1',
      displayName: 'Шинэ',
    );
    expect(session.tokens.tokenType, 'Bearer');
  });

  test('empty error bodies still raise HTTP failures', () async {
    final failing = MogoApiClient(
      baseUrl: 'http://mogo.test/',
      tokens: tokens,
      httpClient: MockClient((request) async => http.Response('nope', 500)),
    );
    addTearDown(failing.close);
    await expectLater(
      failing.getCurrentUser(),
      throwsA(
        isA<MogoApiException>().having(
          (error) => error.statusCode,
          'status',
          500,
        ),
      ),
    );
  });
}
