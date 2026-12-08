import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Adds the bearer token and transparently rotates it once on a 401.
///
/// Uses [QueuedInterceptor] so concurrent 401s are handled one at a time: the
/// first triggers the refresh, the rest notice the stored token changed and
/// simply replay with the new one. Refresh and replay go through
/// [_plainDio] (no interceptors) to avoid re-entrancy deadlocks.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this._storage,
    required this._plainDio,
    required this._onSessionExpired,
  });

  final TokenStorage _storage;
  final Dio _plainDio;
  final void Function() _onSessionExpired;

  static const _retriedKey = 'auth.retried';
  static const refreshPath = '/v1/auth/refresh';

  static bool _isAuthPath(String path) => path.contains('/v1/auth/');

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isAuthPath(options.path)) {
      final tokens = await _storage.readTokens();
      if (tokens != null) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    if (!is401 ||
        _isAuthPath(options.path) ||
        options.extra[_retriedKey] == true) {
      if (is401 && options.extra[_retriedKey] == true) {
        await _expire();
      }
      handler.next(err);
      return;
    }

    final current = await _storage.readTokens();
    if (current == null) {
      await _expire();
      handler.next(err);
      return;
    }

    var accessToken = current.accessToken;
    final sentHeader = options.headers['Authorization'];
    final alreadyRotated = sentHeader != 'Bearer ${current.accessToken}';

    if (!alreadyRotated) {
      try {
        final response = await _plainDio.post<Map<String, dynamic>>(
          refreshPath,
          data: {'refreshToken': current.refreshToken},
        );
        final data = response.data!;
        final newTokens = AuthTokens(
          accessToken: data['accessToken'] as String,
          refreshToken: data['refreshToken'] as String,
        );
        await _storage.saveTokens(newTokens);
        final user = data['user'];
        if (user is Map<String, dynamic>) {
          await _storage.saveUserJson(user);
        }
        accessToken = newTokens.accessToken;
      } catch (_) {
        await _expire();
        handler.next(err);
        return;
      }
    }

    try {
      final data = options.data;
      final retryOptions = options.copyWith(
        // A FormData stream can be sent only once; clone it for the retry.
        data: data is FormData ? data.clone() : data,
        headers: {...options.headers, 'Authorization': 'Bearer $accessToken'},
        extra: {...options.extra, _retriedKey: true},
      );
      final response = await _plainDio.fetch<dynamic>(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      if (retryError.response?.statusCode == 401) await _expire();
      handler.next(retryError);
    }
  }

  Future<void> _expire() async {
    await _storage.clear();
    _onSessionExpired();
  }
}
