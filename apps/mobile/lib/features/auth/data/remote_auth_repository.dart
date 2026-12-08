import 'dart:async';

import '../../../core/network/api_client.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({
    required this._api,
    required this._storage,
    required this._sessionExpired,
    this._onLocalDataCleared,
  });

  final ApiClient _api;
  final TokenStorage _storage;
  final Stream<void> _sessionExpired;
  final Future<void> Function()? _onLocalDataCleared;

  @override
  Stream<void> get sessionExpired => _sessionExpired;

  @override
  Future<User?> restoreSession() async {
    final tokens = await _storage.readTokens();
    if (tokens == null) return null;
    final json = await _storage.readUserJson();
    if (json != null) return User.fromJson(json);
    try {
      return await refreshCurrentUser();
    } on AppFailure {
      return null;
    }
  }

  @override
  Future<User> login({required String email, required String password}) =>
      _persistSession(
        _api.postJson(
          '/v1/auth/login',
          body: {'email': email, 'password': password},
        ),
      );

  @override
  Future<User> register(RegisterInput input) =>
      _persistSession(_api.postJson('/v1/auth/register', body: input.toJson()));

  Future<User> _persistSession(Future<Map<String, dynamic>> call) async {
    final json = await call;
    await _storage.saveTokens(
      AuthTokens(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
      ),
    );
    final userJson = json['user'] as Map<String, dynamic>;
    await _storage.saveUserJson(userJson);
    return User.fromJson(userJson);
  }

  @override
  Future<void> logout() async {
    final tokens = await _storage.readTokens();
    if (tokens != null) {
      try {
        await _api.post(
          '/v1/auth/logout',
          body: {'refreshToken': tokens.refreshToken},
        );
      } on AppFailure {
        // Best effort: local credentials are cleared regardless.
      }
    }
    await _clearLocal();
  }

  @override
  Future<User> refreshCurrentUser() async {
    final json = await _api.getJson('/v1/me');
    final userJson = json['user'] as Map<String, dynamic>;
    await _storage.saveUserJson(userJson);
    return User.fromJson(userJson);
  }

  @override
  Future<void> deleteAccount() async {
    await _api.delete('/v1/me');
    await _clearLocal();
  }

  Future<void> _clearLocal() async {
    await _storage.clear();
    await _onLocalDataCleared?.call();
  }
}
