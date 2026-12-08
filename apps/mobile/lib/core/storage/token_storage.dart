import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
}

/// Persists credentials and the last known user JSON (for offline startup).
abstract interface class TokenStorage {
  Future<AuthTokens?> readTokens();
  Future<void> saveTokens(AuthTokens tokens);
  Future<Map<String, dynamic>?> readUserJson();
  Future<void> saveUserJson(Map<String, dynamic> json);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessKey = 'auth.accessToken';
  static const _refreshKey = 'auth.refreshToken';
  static const _userKey = 'auth.user';

  @override
  Future<AuthTokens?> readTokens() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return AuthTokens(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> saveTokens(AuthTokens tokens) async {
    await _storage.write(key: _accessKey, value: tokens.accessToken);
    await _storage.write(key: _refreshKey, value: tokens.refreshToken);
  }

  @override
  Future<Map<String, dynamic>?> readUserJson() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveUserJson(Map<String, dynamic> json) =>
      _storage.write(key: _userKey, value: jsonEncode(json));

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _userKey);
  }
}

/// Non-persistent storage used in tests and previews.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage({this._tokens, this._user});

  AuthTokens? _tokens;
  Map<String, dynamic>? _user;

  AuthTokens? get tokens => _tokens;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async => _tokens = tokens;

  @override
  Future<Map<String, dynamic>?> readUserJson() async => _user;

  @override
  Future<void> saveUserJson(Map<String, dynamic> json) async => _user = json;

  @override
  Future<void> clear() async {
    _tokens = null;
    _user = null;
  }
}
