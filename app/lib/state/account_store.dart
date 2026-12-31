import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';
import '../models/models.dart';

enum AccountStatus { loading, signedOut, signedIn }

/// Holds the signed-in user and handles sign-in, sign-out and deletion.
class AccountStore extends ChangeNotifier {
  AccountStore(this.api, this.prefs) {
    api.onUnauthorized = () => _clear();
  }

  static const _tokenKey = 'auth_token';

  final ApiClient api;
  final SharedPreferences prefs;

  AccountStatus status = AccountStatus.loading;
  User? user;
  Stats stats = const Stats();

  Future<void> restore() async {
    final token = prefs.getString(_tokenKey);
    if (token == null) {
      status = AccountStatus.signedOut;
      notifyListeners();
      return;
    }
    api.token = token;
    try {
      await refresh();
      status = AccountStatus.signedIn;
    } on ApiException catch (e) {
      // Offline: stay signed in and retry later. Rejected token: sign out.
      status = e.isUnauthorized ? AccountStatus.signedOut : AccountStatus.signedIn;
      if (e.isUnauthorized) await _clear(notify: false);
    }
    notifyListeners();
  }

  Future<void> refresh() async {
    final res = await api.get('/me');
    user = User.fromJson(res['user'] as Map<String, dynamic>);
    stats = Stats.fromJson(res['stats'] as Map<String, dynamic>);
    notifyListeners();
  }

  /// Updates the balance shown everywhere after a purchase or reward.
  void updateUser(Map<String, dynamic> json) {
    user = User.fromJson(json);
    notifyListeners();
  }

  Future<void> register(String email, String password, String name) =>
      _signIn(api.post('/auth/register', {'email': email, 'password': password, 'name': name}));

  Future<void> login(String email, String password) => _signIn(api.post('/auth/login', {'email': email, 'password': password}));

  /// The authorization code lets the server revoke Sign in with Apple when
  /// the account is deleted. No name is sent: players start with a made-up one.
  Future<void> signInWithApple(String identityToken, String authorizationCode) =>
      _signIn(api.post('/auth/apple', {'identityToken': identityToken, 'authorizationCode': authorizationCode}));

  Future<void> signInWithGoogle(String idToken) => _signIn(api.post('/auth/google', {'idToken': idToken}));

  Future<void> rename(String name) async {
    final res = await api.patch('/me', {'name': name});
    updateUser(res['user'] as Map<String, dynamic>);
  }

  Future<void> signOut() => _clear();

  /// Permanently deletes the account and all its data on the server.
  Future<void> deleteAccount() async {
    await api.delete('/me');
    await _clear();
  }

  Future<void> _signIn(Future<Map<String, dynamic>> request) async {
    final res = await request;
    final token = res['token'] as String;
    api.token = token;
    await prefs.setString(_tokenKey, token);
    user = User.fromJson(res['user'] as Map<String, dynamic>);
    status = AccountStatus.signedIn;
    notifyListeners();
    try {
      await refresh();
    } on ApiException {
      // Stats load later; the user is signed in either way.
    }
  }

  Future<void> _clear({bool notify = true}) async {
    api.token = null;
    await prefs.remove(_tokenKey);
    user = null;
    stats = const Stats();
    status = AccountStatus.signedOut;
    if (notify) notifyListeners();
  }
}
