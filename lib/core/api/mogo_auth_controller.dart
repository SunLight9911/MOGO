import 'package:flutter/foundation.dart';

import '../constants/mogo_copy.dart';
import 'mogo_api_client.dart';
import 'mogo_api_exception.dart';
import 'mogo_api_models.dart';
import 'mogo_token_store.dart';

/// Signed-in session for a configured API. Local-only builds never create one.
class MogoAuthController extends ChangeNotifier {
  MogoAuthController({required this.client, required this.tokens});

  final MogoApiClient client;
  final MogoTokenStore tokens;

  MogoUser? _user;
  bool _busy = false;
  String? _message;
  bool _offline = false;

  MogoUser? get user => _user;

  bool get isLoggedIn => _user != null;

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
        final pair = await client.refresh(refreshToken);
        await tokens.save(
          accessToken: pair.accessToken,
          refreshToken: pair.refreshToken,
        );
      }
      _user = await client.getCurrentUser();
      _offline = false;
      _message = null;
    } on MogoApiException catch (error) {
      if (error.offline) {
        _offline = true;
        _message = MogoCopy.offlineBanner;
      } else {
        await tokens.clear();
        _user = null;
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
    await tokens.clear();
    _user = null;
    _busy = false;
    _message = null;
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      await client.deleteCurrentUser();
      await tokens.clear();
      _user = null;
      _busy = false;
      notifyListeners();
      return true;
    } on MogoApiException catch (error) {
      _busy = false;
      _offline = error.offline;
      _message = error.offline
          ? MogoCopy.offlineBanner
          : MogoCopy.registerFailed;
      notifyListeners();
      return false;
    }
  }

  Future<void> handleSessionExpired() async {
    await tokens.clear();
    _user = null;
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
      _user = session.user;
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
}
