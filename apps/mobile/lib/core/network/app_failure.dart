import 'package:dio/dio.dart';

/// Broad categories the UI can react to.
enum FailureKind {
  /// No connection, DNS failure or timeout: the request may be retried later.
  network,

  /// Session is no longer valid (refresh failed).
  unauthorized,

  /// 400/422 validation or business-rule rejection.
  validation,

  /// 404.
  notFound,

  /// 409.
  conflict,

  /// 5xx.
  server,

  /// Anything else (parsing errors, unexpected states).
  unknown,
}

class FieldError {
  const FieldError({required this.field, required this.message});

  factory FieldError.fromJson(Map<String, dynamic> json) => FieldError(
    field: json['field'] as String? ?? '',
    message: json['message'] as String? ?? '',
  );

  final String field;
  final String message;
}

/// Typed failure surfaced by every repository. Never leaks [DioException].
class AppFailure implements Exception {
  const AppFailure({
    required this.kind,
    this.status,
    this.code,
    this.detail,
    this.fieldErrors = const [],
  });

  const AppFailure.network() : this(kind: FailureKind.network);

  const AppFailure.unknown([String? detail])
    : this(kind: FailureKind.unknown, detail: detail);

  final FailureKind kind;
  final int? status;

  /// Machine-readable code from the API problem body (e.g. `UNDERAGE`).
  final String? code;
  final String? detail;
  final List<FieldError> fieldErrors;

  bool get isNetwork => kind == FailureKind.network;

  /// Whether retrying the same request later could succeed.
  bool get isRetryable =>
      kind == FailureKind.network || kind == FailureKind.server;

  factory AppFailure.fromDio(DioException e) {
    final inner = e.error;
    if (inner is AppFailure) return inner;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const AppFailure.network();
      case DioExceptionType.badResponse:
        return AppFailure.fromResponse(
          e.response?.statusCode,
          e.response?.data,
        );
      case DioExceptionType.transformTimeout:
      case DioExceptionType.cancel:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return AppFailure.unknown(e.message);
    }
  }

  /// Maps an RFC 9457-style problem body to a failure.
  factory AppFailure.fromResponse(int? status, Object? body) {
    String? code;
    String? detail;
    var errors = const <FieldError>[];
    if (body is Map) {
      code = body['code'] as String?;
      detail = (body['detail'] ?? body['title']) as String?;
      final rawErrors = body['errors'];
      if (rawErrors is List) {
        errors = rawErrors
            .whereType<Map>()
            .map((m) => FieldError.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      }
    }
    final kind = switch (status) {
      401 => FailureKind.unauthorized,
      400 || 422 => FailureKind.validation,
      404 => FailureKind.notFound,
      409 => FailureKind.conflict,
      final s? when s >= 500 => FailureKind.server,
      _ => FailureKind.unknown,
    };
    return AppFailure(
      kind: kind,
      status: status,
      code: code,
      detail: detail,
      fieldErrors: errors,
    );
  }

  @override
  String toString() => 'AppFailure($kind, status: $status, code: $code)';
}
