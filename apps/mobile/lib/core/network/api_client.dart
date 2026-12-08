import 'dart:convert';

import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'app_failure.dart';
import 'auth_interceptor.dart';

BaseOptions _baseOptions(String baseUrl) => BaseOptions(
  baseUrl: baseUrl,
  connectTimeout: const Duration(seconds: 10),
  receiveTimeout: const Duration(seconds: 20),
  sendTimeout: const Duration(seconds: 20),
  contentType: Headers.jsonContentType,
  responseType: ResponseType.json,
);

/// Builds the authenticated Dio used by every repository.
///
/// [adapter] lets tests inject a fake [HttpClientAdapter].
Dio createAuthenticatedDio({
  required String baseUrl,
  required TokenStorage storage,
  required void Function() onSessionExpired,
  HttpClientAdapter? adapter,
}) {
  final plain = Dio(_baseOptions(baseUrl));
  final dio = Dio(_baseOptions(baseUrl));
  if (adapter != null) {
    plain.httpClientAdapter = adapter;
    dio.httpClientAdapter = adapter;
  }
  dio.interceptors.add(
    AuthInterceptor(
      storage: storage,
      plainDio: plain,
      onSessionExpired: onSessionExpired,
    ),
  );
  return dio;
}

/// Thin JSON wrapper that converts transport errors into [AppFailure].
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? query,
  }) => _guard(() => _dio.get<Object?>(path, queryParameters: query));

  Future<Map<String, dynamic>> postJson(String path, {Object? body}) =>
      _guard(() => _dio.post<Object?>(path, data: body));

  Future<Map<String, dynamic>> putJson(String path, {Object? body}) =>
      _guard(() => _dio.put<Object?>(path, data: body));

  Future<Map<String, dynamic>> patchJson(String path, {Object? body}) =>
      _guard(() => _dio.patch<Object?>(path, data: body));

  /// Uploads one file as `multipart/form-data` (Dio sets the boundary header).
  Future<Map<String, dynamic>> postMultipartFile(
    String path, {
    required String field,
    required List<int> bytes,
    required String filename,
  }) => _guard(
    () => _dio.post<Object?>(
      path,
      data: FormData.fromMap({
        field: MultipartFile.fromBytes(bytes, filename: filename),
      }),
    ),
  );

  Future<void> post(String path, {Object? body}) =>
      _guard(() => _dio.post<Object?>(path, data: body));

  Future<void> delete(String path) => _guard(() => _dio.delete<Object?>(path));

  /// Downloads a file body as bytes, with the filename from
  /// `Content-Disposition` when the server sends one.
  Future<({List<int> bytes, String? filename})> getBytes(String path) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      final disposition = response.headers.value('content-disposition');
      final match = disposition == null
          ? null
          : RegExp(r'filename="([^"]+)"').firstMatch(disposition);
      return (bytes: response.data ?? const <int>[], filename: match?.group(1));
    } on DioException catch (e) {
      // Error bodies arrive as bytes too: decode the problem JSON if possible.
      final data = e.response?.data;
      if (e.type == DioExceptionType.badResponse && data is List<int>) {
        Object? body;
        try {
          body = jsonDecode(utf8.decode(data));
        } on FormatException {
          body = null;
        }
        throw AppFailure.fromResponse(e.response?.statusCode, body);
      }
      throw AppFailure.fromDio(e);
    }
  }

  Future<Map<String, dynamic>> _guard(
    Future<Response<Object?>> Function() call,
  ) async {
    try {
      final response = await call();
      final data = response.data;
      if (data is Map<String, dynamic>) return data;
      return const {};
    } on DioException catch (e) {
      throw AppFailure.fromDio(e);
    } on AppFailure {
      rethrow;
    } on TypeError catch (e) {
      throw AppFailure.unknown(e.toString());
    }
  }
}
