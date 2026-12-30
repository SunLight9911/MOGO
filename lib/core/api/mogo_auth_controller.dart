import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/mogo_copy.dart';
import 'mogo_api_client.dart';
import 'mogo_api_exception.dart';
import 'mogo_api_models.dart';
import 'mogo_token_store.dart';

/// Signed-in session for a configured API. Local-only builds never create one.
class MogoAuthController extends ChangeNotifier {
  MogoAuthController({
    required this.client,
    required this.tokens,
    this.prefs,
    this.onAccountDeleted,
  });

  static const cachedUserKey = 'mogo.cached_user';

  final MogoApiClient client;
  final MogoTokenStore tokens;
  final SharedPreferences? prefs;
  final Future<void> Function(String userId)? onAccountDeleted;

  MogoUser? _user;
  bool _busy = false;
  bool _heldOffline = false;
  String? _message;
  bool _offline = false;

  MogoUser? get user => _user;

  bool get isLoggedIn => _user != null || _heldOffline;

  bool get busy => _busy;

  String? get message => _message;

  bool get offline => _offline;

  Future<void> restore() async {
    final refreshToken = await tokens.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return;
    }
    try {
      if (tokens.accessToken == null) {
        final refreshed = await client.refreshSession();
        if (!refreshed) {
          await tokens.clear();
          await _clearCachedUser();
          _user = null;
          _heldOffline = false;
          notifyListeners();
          return;
        }
      }
      _user = await client.getCurrentUser();
      client.beginSession();
      await _cacheUser(_user!);
      _heldOffline = false;
      _offline = false;
      _message = null;
    } on MogoApiException catch (error) {
      if (_isAuthRejection(error)) {
        await tokens.clear();
        await _clearCachedUser();
        _user = null;
        _heldOffline = false;
      } else {
        _user = _readCachedUser() ?? _user;
        _heldOffline = true;
        _offline = true;
        _message = MogoCopy.offlineBanner;
      }
    }
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) {
    return _authenticate(
      () => client.login(email: email.trim(), password: password),
      fallback: MogoCopy.loginFailed,
    );
  }

  Future<bool> register({
    required String email,
    required String password,
    String? displayName,
  }) {
    return _authenticate(
      () => client.register(
        email: email.trim(),
        password: password,
        displayName: displayName,
      ),
      fallback: MogoCopy.registerFailed,
    );
  }

  Future<void> logout() async {
    _busy = true;
    notifyListeners();
    final refreshToken = await tokens.readRefreshToken();
    try {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await client.logout(refreshToken);
      }
    } on MogoApiException {
      // Local sign-out still proceeds when the network is down.
    }
    client.endSession();
    await tokens.clear();
    await _clearCachedUser();
    _user = null;
    _heldOffline = false;
    _busy = false;
    _message = null;
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      final userId = _user?.id;
      await client.deleteCurrentUser();
      client.endSession();
      await tokens.clear();
      await _clearCachedUser();
      if (userId != null) {
        await onAccountDeleted?.call(userId);
      }
      _user = null;
      _heldOffline = false;
      _busy = false;
      notifyListeners();
      return true;
    } on MogoApiException catch (error) {
      _busy = false;
      _offline = error.offline;
      _message = error.offline
          ? MogoCopy.offlineBanner
          : MogoCopy.deleteAccountFailed;
      notifyListeners();
      return false;
    }
  }

  Future<void> handleSessionExpired() async {
    client.endSession();
    await tokens.clear();
    await _clearCachedUser();
    _user = null;
    _heldOffline = false;
    _message = MogoCopy.loginFailed;
    notifyListeners();
  }

  void clearMessage() {
    if (_message == null) {
      return;
    }
    _message = null;
    notifyListeners();
  }

  Future<bool> _authenticate(
    Future<MogoAuthSession> Function() start, {
    required String fallback,
  }) async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      final session = await start();
      await tokens.save(
        accessToken: session.tokens.accessToken,
        refreshToken: session.tokens.refreshToken,
      );
      client.beginSession();
      _user = session.user;
      await _cacheUser(session.user);
      _heldOffline = false;
      _offline = false;
      _busy = false;
      notifyListeners();
      return true;
    } on MogoApiException catch (error) {
      _busy = false;
      _offline = error.offline;
      _message = _friendly(error, fallback);
      notifyListeners();
      return false;
    }
  }

  String _friendly(MogoApiException error, String fallback) {
    if (error.offline) {
      return MogoCopy.offlineBanner;
    }
    return switch (error.code) {
      'invalid_credentials' => MogoCopy.loginFailed,
      'email_taken' => MogoCopy.emailTaken,
      'validation_error' => fallback,
      _ => fallback,
    };
  }

  bool _isAuthRejection(MogoApiException error) {
    return error.statusCode == 401;
  }

  Future<void> _cacheUser(MogoUser user) async {
    final store = prefs;
    if (store == null) {
      return;
    }
    await store.setString(
      cachedUserKey,
      jsonEncode(<String, Object?>{
        'id': user.id,
        'email': user.email,
        'displayName': user.displayName,
        'locale': user.locale,
        'premium': <String, Object?>{
          'active': user.premium.active,
          'plan': user.premium.plan,
          'paidUntil': user.premium.paidUntil,
        },
        'createdAt': user.createdAt,
      }),
    );
  }

  MogoUser? _readCachedUser() {
    final raw = prefs?.getString(cachedUserKey);
    if (raw == null) {
      return null;
    }
    try {
      return MogoUser.fromJson(mogoJsonMap(jsonDecode(raw)));
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearCachedUser() async {
    await prefs?.remove(cachedUserKey);
  }
}
