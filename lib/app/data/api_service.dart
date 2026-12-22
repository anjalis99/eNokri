import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../controllers/internet_controller.dart';
import '../utils/app_constants.dart';
import '../../core/session/session_manager.dart';
import 'api_config.dart';
import 'user_storage.dart';

class ApiResult {
  final int statusCode;
  final Map<String, dynamic> body;

  const ApiResult({required this.statusCode, required this.body});

  bool get isSuccess =>
      statusCode >= 200 && statusCode < 300 && body['success'] != false;

  String get message => body['message']?.toString().trim() ?? '';
}

class ApiService {
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal() : _httpClient = http.Client();

  ApiService.withClient(this._httpClient);

  final http.Client _httpClient;
  final ApiConfig _apiConfig = ApiConfig();

  /// Blocks the request when offline and surfaces the global overlay.
  Future<void> _ensureOnline() async {
    if (!Get.isRegistered<InternetController>()) return;
    final net = Get.find<InternetController>();
    if (net.hasConnection) return;

    // One fresh check in case the Rx flag is briefly stale.
    final online = await net.checkConnection();
    if (!online) {
      net.markOffline();
      throw AppConstants.errorNoInternet;
    }
  }

  /// After a transport failure, confirm offline vs slow/server error.
  Future<Never> _rethrowNetworkAware(Object e, String prefix) async {
    if (_looksLikeNetworkFailure(e) && Get.isRegistered<InternetController>()) {
      final net = Get.find<InternetController>();
      final online = await net.checkConnection();
      if (!online) {
        net.markOffline();
        throw AppConstants.errorNoInternet;
      }
    }
    throw '$prefix$e';
  }

  bool _looksLikeNetworkFailure(Object e) {
    if (e is SocketException) return true;
    if (e is http.ClientException) return true;
    if (e is TimeoutException) return false; // slow network ≠ no internet
    final s = e.toString().toLowerCase();
    return s.contains('socketexception') ||
        s.contains('clientexception') ||
        s.contains('network is unreachable') ||
        s.contains('failed host lookup') ||
        s.contains('connection refused') ||
        s.contains('connection reset') ||
        s.contains('no address associated');
  }

  Future<dynamic> get(String endpoint) async {
    await _ensureOnline();
    try {
      final response = await _httpClient
          .get(Uri.parse('${_apiConfig.baseUrl}$endpoint'), headers: _getHeaders())
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in GET request: ');
    }
  }

  Future<dynamic> post(String endpoint, {Map<String, dynamic>? body}) async =>
      _handleResponse(await _postJson(endpoint, body));

  Future<ApiResult> postStatus(String endpoint, {Map<String, dynamic>? body}) async =>
      _toResult(await _postJson(endpoint, body));

  Future<http.Response> _postJson(String endpoint, Map<String, dynamic>? body) async {
    await _ensureOnline();
    try {
      return await _httpClient
          .post(
            Uri.parse('${_apiConfig.baseUrl}$endpoint'),
            headers: _getHeaders(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in POST request: ');
    }
  }

  Future<dynamic> put(String endpoint, {Map<String, dynamic>? body}) async {
    await _ensureOnline();
    try {
      final response = await _httpClient
          .put(
            Uri.parse('${_apiConfig.baseUrl}$endpoint'),
            headers: _getHeaders(),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      return _handleResponse(response);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in PUT request: ');
    }
  }

  Future<dynamic> delete(String endpoint) async {
    await _ensureOnline();
    try {
      final response = await _httpClient
          .delete(Uri.parse('${_apiConfig.baseUrl}$endpoint'), headers: _getHeaders())
          .timeout(const Duration(seconds: 30));

      return _handleResponse(response);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in DELETE request: ');
    }
  }

  Future<dynamic> postMultipart(
    String endpoint, {
    Map<String, String>? fields,
  }) async => _handleResponse(await _postForm(endpoint, fields));

  Future<ApiResult> postMultipartStatus(
    String endpoint, {
    Map<String, String>? fields,
  }) async => _toResult(await _postForm(endpoint, fields));

  Future<http.Response> _postForm(
    String endpoint,
    Map<String, String>? fields,
  ) async {
    await _ensureOnline();
    final fullUrl = '${_apiConfig.baseUrl}$endpoint';

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(fullUrl),
      );

      if (fields != null) {
        request.fields.addAll(fields);
      }

      request.headers['Accept'] = 'application/json';

      return await _httpClient.send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error: ');
    }
  }

  Future<dynamic> postMultipartWithFile(
    String endpoint, {
    Map<String, String>? fields,
    String? filePath,
    String fileFieldName = 'file',
  }) async {
    await _ensureOnline();
    try {
      final fullUrl = '${_apiConfig.baseUrl}$endpoint';

      var request = http.MultipartRequest(
        'POST',
        Uri.parse(fullUrl),
      );

      if (fields != null) {
        request.fields.addAll(fields);
      }

      if (filePath != null && filePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(fileFieldName, filePath),
        );
      }

      request.headers['Accept'] = 'application/json';

      final response = await _sendMultipart(request, const Duration(seconds: 60));


      return _handleResponse(response);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in Multipart POST with file: ');
    }
  }

  Future<dynamic> getWithAuth(String endpoint) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    try {
      final response = await _httpClient
          .get(Uri.parse('${_apiConfig.baseUrl}$endpoint'), headers: authHeaders)
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in GET request: ');
    }
  }

  Future<dynamic> postMultipartWithFileAndAuth(
    String endpoint, {
    Map<String, String>? fields,
    String? filePath,
    String fileFieldName = 'file',
    http.MultipartFile? attachment,
  }) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    final fullUrl = '${_apiConfig.baseUrl}$endpoint';
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(fullUrl),
      );
      if (fields != null) request.fields.addAll(fields);
      if (attachment != null) {
        request.files.add(attachment);
      } else if (filePath != null && filePath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(fileFieldName, filePath));
      }
      request.headers.addAll(authHeaders);
      final response = await _sendMultipart(request, const Duration(seconds: 60));
      return _handleResponse(response, authorization: authHeaders['Authorization']);
    } on TimeoutException {
      rethrow;
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in Multipart POST with auth: ');
    }
  }

  /// Flexible multipart POST supporting multiple list fields and multiple files.
  /// [listFields] — entries like {'certification_ids[]': ['1','2']}
  /// [files] — entries like {'certification_documents[1]': '/path/to/file.jpg'}
  Future<dynamic> postMultipartFlexibleAuth(
    String endpoint, {
    Map<String, String>? fields,
    Map<String, List<String>>? listFields,
    Map<String, String>? files,
  }) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${_apiConfig.baseUrl}$endpoint'),
      );
      request.headers.addAll(authHeaders);
      if (fields != null) request.fields.addAll(fields);
      // Use MultipartFile.fromString for list fields so duplicate keys work
      if (listFields != null) {
        listFields.forEach((key, values) {
          for (final v in values) {
            request.files.add(http.MultipartFile.fromString(key, v));
          }
        });
      }
      if (files != null) {
        for (final entry in files.entries) {
          request.files.add(
              await http.MultipartFile.fromPath(entry.key, entry.value));
        }
      }
      final response = await _sendMultipart(request, const Duration(seconds: 60));
      return _handleResponse(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in flexible multipart POST: ');
    }
  }

  Map<String, String> _getHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  Future<dynamic> getAuth(String endpoint) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    try {
      final response = await _httpClient
          .get(
            Uri.parse('${_apiConfig.baseUrl}$endpoint'),
            headers: {..._getHeaders(), ...authHeaders},
          )
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in GET request: ');
    }
  }

  Map<String, String> _getAuthHeaders() {
    final us = UserStorage();
    final headers = <String, String>{'Accept': 'application/json'};
    if (us.token.isNotEmpty) {
      headers['Authorization'] = '${us.tokenType} ${us.token}';
    }
    return headers;
  }

  Future<dynamic> postWithAuth(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    final fullUrl = '${_apiConfig.baseUrl}$endpoint';
    try {
      final response = await _httpClient
          .post(
            Uri.parse(fullUrl),
            headers: {..._getHeaders(), ...authHeaders},
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in POST request: ');
    }
  }

  Future<dynamic> deleteWithAuth(String endpoint) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    try {
      final response = await _httpClient
          .delete(
            Uri.parse('${_apiConfig.baseUrl}$endpoint'),
            headers: {..._getHeaders(), ...authHeaders},
          )
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in DELETE request: ');
    }
  }

  /// Aggregated home payload including `jobs_badge.new_jobs_count`.
  Future<dynamic> getHome() => getAuth(ApiConfig.homeEndpoint);

  /// Lightweight badge refresh (app resume, push notification).
  Future<dynamic> getNewJobsCount() => getAuth(ApiConfig.jobsNewCountEndpoint);

  /// Clears the new-jobs badge when the user opens All Jobs.
  Future<dynamic> markJobsSeen() =>
      postWithAuth(ApiConfig.jobsMarkSeenEndpoint);

  /// GET that keeps the HTTP status (needed to tell 422 / 503 apart).
  Future<ApiResult> getWithAuthStatus(String endpoint) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    try {
      final response = await _httpClient
          .get(
            Uri.parse('${_apiConfig.baseUrl}$endpoint'),
            headers: {..._getHeaders(), ...authHeaders},
          )
          .timeout(const Duration(seconds: 30));
      return _toResult(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in GET request: ');
    }
  }

  /// POST that keeps the HTTP status (needed to tell 422 / 503 apart).
  Future<ApiResult> postWithAuthStatus(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final authHeaders = _getAuthHeaders();
    await _ensureOnline();
    try {
      final response = await _httpClient
          .post(
            Uri.parse('${_apiConfig.baseUrl}$endpoint'),
            headers: {..._getHeaders(), ...authHeaders},
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));
      return _toResult(response, authorization: authHeaders['Authorization']);
    } catch (e) {
      if (e == AppConstants.errorNoInternet) rethrow;
      return await _rethrowNetworkAware(e, 'Error in POST request: ');
    }
  }

  Future<http.Response> _sendMultipart(
    http.MultipartRequest request,
    Duration timeout,
  ) async {
    final client = http.Client();
    try {
      return await client.send(request).then(http.Response.fromStream).timeout(timeout);
    } finally {
      client.close();
    }
  }

  void _handleUnauthorized(http.Response response, String? authorization) {
    if (response.statusCode == 401 &&
        authorization != null &&
        authorization == _getAuthHeaders()['Authorization']) {
      SessionManager.handleUserUnauthorized();
    }
  }

  ApiResult _toResult(http.Response response, {String? authorization}) {
    _handleUnauthorized(response, authorization);
    Map<String, dynamic> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        body = decoded is Map<String, dynamic> ? decoded : {'success': false};
      } on FormatException {
        body = {'success': false};
      }
    }
    return ApiResult(statusCode: response.statusCode, body: body);
  }

  dynamic _handleResponse(http.Response response, {String? authorization}) {
    _handleUnauthorized(response, authorization);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body);
    }
    // For error responses, try to return the parsed JSON body so callers
    // can display the API's own message (e.g. "Invalid OTP").
    if (response.body.isNotEmpty) {
      try {
        return jsonDecode(response.body);
      } catch (_) {}
    }
    // Fallback throws when body is empty or not parseable
    if (response.statusCode == 401) throw 'Unauthorized';
    if (response.statusCode == 403) throw 'Forbidden';
    if (response.statusCode == 404) throw 'Not Found';
    if (response.statusCode == 500) throw 'Server Error';
    throw 'Error: ${response.statusCode}';
  }
}
