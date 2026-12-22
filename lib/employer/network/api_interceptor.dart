import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide FormData, Response;
import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import '../constants/api_constants.dart';
import '../routes/app_routes.dart';
import '../services/connectivity_service.dart';
import '../storage/app_preferences.dart';
import 'api_exception.dart';

class ApiInterceptor extends Interceptor {
  static const expectedEmployerToken = 'expectedEmployerToken';

  final _refreshes = <String, Future<String?>>{};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Block requests when offline — show global No Internet overlay.
    if (Get.isRegistered<ConnectivityService>() &&
        !ConnectivityService.to.hasInternet) {
      ConnectivityService.to.showNoInternetOverlay();
      return handler.reject(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: ApiException.noInternet(),
          message: 'No internet connection',
        ),
      );
    }

    // Attach auth token
    final token = AppPreferences.getToken();
    final expectedToken = options.extra.remove(expectedEmployerToken);
    if (expectedToken is String && !_isCurrent(expectedToken)) {
      return handler.reject(DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
      ));
    }
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Accept'] = 'application/json';
    if (options.data is! FormData) {
      options.headers['Content-Type'] = 'application/json';
    }
    // So About/features (and other localized APIs) return HI or EN correctly.
    final lang = AppPreferences.getLocale().languageCode;
    options.headers['Accept-Language'] = lang;
    options.headers['lang'] = lang;

    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) _logJobStatusResponse(response);
    super.onResponse(response, handler);
  }

  static final _jobStatusPath =
      RegExp(r'/employer/jobs/\d+(?:/update)?$');

  void _logJobStatusResponse(Response response) {
    final request = response.requestOptions;
    if (!_jobStatusPath.hasMatch(request.uri.path)) return;
    final isUpdate = request.method == 'PUT' ||
        (request.method == 'POST' && request.path.endsWith('/update'));
    if (!isUpdate && request.method != 'GET') return;
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    final job = data is Map && data['job'] is Map ? data['job'] : data;
    final submitted = request.data;
    debugPrint(
      '[EmployerJobStatus] ${request.method} HTTP ${response.statusCode} '
      'requested=${_safeJobStatus(submitted is Map ? submitted['status'] : null)} '
      'requested_is_active=${_safeFlag(submitted is Map ? submitted['is_active'] : null)} '
      'success=${_safeFlag(body is Map ? body['success'] : null)} '
      'status=${_safeJobStatus(job is Map ? job['status'] : null)} '
      'job_state=${_safeJobStatus(job is Map ? job['job_state'] : null)} '
      'is_active=${_safeFlag(job is Map ? job['is_active'] : null)}',
    );
  }

  static String? _safeJobStatus(Object? value) {
    if (value is! String) return null;
    final status = value.trim().toLowerCase();
    return const {
      'active', 'draft', 'published', 'inactive', 'paused', 'closed', 'pending',
    }.contains(status) ? status : null;
  }

  static bool? _safeFlag(Object? value) => switch (value) {
    true || 1 || '1' || 'true' => true,
    false || 0 || '0' || 'false' => false,
    _ => null,
  };

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final response = err.response;
    if (kDebugMode && response != null) _logJobStatusResponse(response);
    // Mid-request disconnect: surface global offline UI (timeouts stay timeouts).
    if (err.type == DioExceptionType.connectionError &&
        Get.isRegistered<ConnectivityService>()) {
      final service = ConnectivityService.to;
      if (!service.hasInternet) {
        service.showNoInternetOverlay();
      } else {
        // Re-verify reachability; timeouts do not take this path.
        unawaited(service.verifyInternet());
      }
    }

    final token = AppPreferences.getToken();
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        token == null ||
        options.headers['Authorization'] != 'Bearer $token' ||
        !_isCurrent(token)) {
      return handler.next(err);
    }

    try {
      final refreshed = await _refreshes.putIfAbsent(token, () async {
        try {
          return await _refreshToken(token, options);
        } finally {
          _refreshes.remove(token);
        }
      });
      if (refreshed == null || !_isCurrent(refreshed)) {
        return handler.next(err);
      }

      final data = options.data;
      final retry = options.copyWith(
        headers: {...options.headers, 'Authorization': 'Bearer $refreshed'},
        data: data is FormData ? data.clone() : data,
      );
      final dio = Dio();
      try {
        final response = await dio.fetch<dynamic>(retry);
        if (!_isCurrent(refreshed)) return handler.next(err);
        handler.resolve(response);
      } on DioException catch (retryError) {
        if (retryError.response?.statusCode == 401) _expire(refreshed);
        handler.next(retryError);
      } finally {
        dio.close();
      }
    } on DioException catch (refreshError) {
      if (refreshError.response?.statusCode == 401) _expire(token);
      handler.next(refreshError);
    }
  }

  bool _isCurrent(String token) =>
      SessionManager.activeType == AccountType.employer &&
      AppPreferences.isLoggedIn() &&
      AppPreferences.getToken() == token;

  Future<String?> _refreshToken(String token, RequestOptions request) async {
    final refreshToken = AppPreferences.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      _expire(token);
      return null;
    }

    final dio = Dio(BaseOptions(
      baseUrl: request.baseUrl,
      connectTimeout: request.connectTimeout,
      receiveTimeout: request.receiveTimeout,
      sendTimeout: request.sendTimeout,
    ));
    try {
      final response = await dio.post<dynamic>(
        ApiConstants.refreshToken,
        data: {'refresh_token': refreshToken},
      );
      if (!_isCurrent(token) ||
          AppPreferences.getRefreshToken() != refreshToken) {
        return null;
      }
      final body = response.data;
      final data = body is Map ? body['data'] : null;
      final newToken = data is Map ? data['token'] : null;
      final newRefresh = data is Map ? data['refresh_token'] : null;
      if (newToken is! String || newToken.isEmpty) return null;
      AppPreferences.saveToken(newToken);
      if (newRefresh is String && newRefresh.isNotEmpty) {
        AppPreferences.saveRefreshToken(newRefresh);
      }
      return newToken;
    } finally {
      dio.close();
    }
  }

  void _expire(String token) {
    if (!_isCurrent(token)) return;
    SessionManager.logoutEmployer(destination: AppRoutes.login);
  }

  /// Converts a DioException to an ApiException
  static ApiException handleDioError(DioException e) {
    if (e.error is ApiException) {
      return e.error as ApiException;
    }

    final statusCode = e.response?.statusCode;
    final body = e.response?.data;
    final bodyMap = body is Map ? Map<String, dynamic>.from(body) : null;
    final serverMsg = _extractServerMessage(bodyMap);
    final registrationData = bodyMap?['data'];
    final registerCanLogin =
        e.requestOptions.uri.path.endsWith(ApiConstants.registerSendOtp) &&
        registrationData is Map &&
        registrationData['can_login'] == true;
    if (statusCode == 409 || registerCanLogin) {
      return ApiException(
        message: serverMsg ?? 'This request conflicts with an existing record.',
        statusCode: statusCode,
        data: bodyMap,
      );
    }

    // If server sent a clear business message, always surface it.
    if (serverMsg != null &&
        serverMsg.isNotEmpty &&
        statusCode != null &&
        statusCode >= 400) {
      final type = switch (statusCode) {
        401 => ApiExceptionType.unauthorized,
        403 => ApiExceptionType.forbidden,
        404 => ApiExceptionType.notFound,
        400 || 422 => ApiExceptionType.badRequest,
        >= 500 => ApiExceptionType.serverError,
        _ => ApiExceptionType.unknown,
      };
      return ApiException(
        message: serverMsg,
        statusCode: statusCode,
        type: type,
        data: bodyMap,
      );
    }

    if (e.type == DioExceptionType.connectionError) {
      return ApiException.noInternet();
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return ApiException.timeout();
    }
    // Only treat as offline when there is truly no response body.
    if (e.type == DioExceptionType.unknown && e.response == null) {
      return ApiException.noInternet();
    }

    final dataRaw = bodyMap?['data'];
    final data = dataRaw is Map
        ? Map<String, dynamic>.from(dataRaw)
        : null;

    switch (statusCode) {
      case 400:
        return ApiException.badRequest(serverMsg);
      case 401:
        return ApiException.unauthorized();
      case 403:
        return ApiException.forbidden(
          serverMsg ?? 'Access denied. Please contact support.',
          data,
        );
      case 404:
        return ApiException.notFound(serverMsg);
      case 405:
        return const ApiException(
          message: 'The server does not support this action.',
          statusCode: 405,
        );
      case 422:
        return ApiException(
          message: serverMsg ?? 'Please check your details and try again.',
          statusCode: 422,
          type: ApiExceptionType.badRequest,
          data: bodyMap,
        );
      case 500:
      case 502:
      case 503:
        return ApiException.serverError(serverMsg);
      default:
        return ApiException.unknown(serverMsg);
    }
  }

  /// Prefer top-level `message`, else first Laravel `errors.*` entry.
  static String? _extractServerMessage(Map<String, dynamic>? body) {
    if (body == null) return null;
    final top = body['message']?.toString().trim();
    if (top != null && top.isNotEmpty) return top;

    final errors = body['errors'];
    if (errors is Map) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) {
          final first = value.first?.toString().trim();
          if (first != null && first.isNotEmpty) return first;
        } else if (value is String && value.trim().isNotEmpty) {
          return value.trim();
        }
      }
    }
    return null;
  }
}
