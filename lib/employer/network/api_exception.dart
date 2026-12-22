/// Unified API exception model.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final ApiExceptionType type;
  final Map<String, dynamic>? data;

  const ApiException({
    required this.message,
    this.statusCode,
    this.type = ApiExceptionType.unknown,
    this.data,
  });

  factory ApiException.noInternet() => const ApiException(
        message: 'No internet connection. Please check your network.',
        type: ApiExceptionType.noInternet,
      );

  factory ApiException.timeout() => const ApiException(
        message: 'Request timed out. Please try again.',
        type: ApiExceptionType.timeout,
      );

  factory ApiException.unauthorized() => const ApiException(
        message: 'Session expired. Please login again.',
        statusCode: 401,
        type: ApiExceptionType.unauthorized,
      );

  factory ApiException.forbidden([
    String? message,
    Map<String, dynamic>? data,
  ]) =>
      ApiException(
        message: message ?? 'Access denied. Please contact support.',
        statusCode: 403,
        type: ApiExceptionType.forbidden,
        data: data,
      );

  factory ApiException.serverError([String? message]) => ApiException(
        message: message ?? 'Server error. Please try again later.',
        type: ApiExceptionType.serverError,
      );

  factory ApiException.badRequest([String? message]) => ApiException(
        message: message ?? 'Invalid request. Please check your input.',
        statusCode: 400,
        type: ApiExceptionType.badRequest,
      );

  factory ApiException.notFound([String? message]) => ApiException(
        message: message ?? 'Requested resource not found.',
        statusCode: 404,
        type: ApiExceptionType.notFound,
      );

  factory ApiException.unknown([String? message]) => ApiException(
        message: message ?? 'Something went wrong. Please try again.',
        type: ApiExceptionType.unknown,
      );

  /// User-facing copy (never show raw technical jargon).
  String get userMessage => message;

  @override
  String toString() => message;
}

enum ApiExceptionType {
  noInternet,
  timeout,
  unauthorized,
  forbidden,
  serverError,
  badRequest,
  notFound,
  unknown,
}
