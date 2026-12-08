import 'user.dart';

abstract interface class AuthRepository {
  /// Returns the stored user if a session exists (works offline).
  Future<User?> restoreSession();

  Future<User> login({required String email, required String password});

  Future<User> register(RegisterInput input);

  /// Revokes the refresh token (best effort) and clears local credentials.
  Future<void> logout();

  /// Re-reads `GET /v1/me` and updates the stored user.
  Future<User> refreshCurrentUser();

  /// `DELETE /v1/me` and clears local data.
  Future<void> deleteAccount();

  /// Emits when the session can no longer be refreshed.
  Stream<void> get sessionExpired;
}
