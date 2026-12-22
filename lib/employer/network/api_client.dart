import 'package:dio/dio.dart';
import '../constants/app_constants.dart';
import '../core/app_config.dart';
import 'api_interceptor.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient._();

  static ApiClient? _instance;
  static ApiClient get instance => _instance ??= ApiClient._();

  Dio? _dio;
  Dio get _client {
    if (_dio == null) init();
    return _dio!;
  }

  /// Call after [AppConfig.setBaseUrl] to pick up the new URL immediately.
  void reinit() {
    _dio?.interceptors.clear();
    _dio?.close();
    _buildDio();
  }

  void init() => _buildDio();

  void _buildDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout:
            const Duration(milliseconds: AppConstants.connectionTimeout),
        receiveTimeout:
            const Duration(milliseconds: AppConstants.receiveTimeout),
        sendTimeout:
            const Duration(milliseconds: AppConstants.receiveTimeout),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
    _dio!.interceptors.add(ApiInterceptor());

  }

  // ── GET ────────────────────────────────────────────────
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final response = await _client.get(
        path,
        queryParameters: queryParams,
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiInterceptor.handleDioError(e);
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }

  // ── POST ───────────────────────────────────────────────
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) => _post(path, data: data, queryParams: queryParams);

  Future<dynamic> postForEmployerSession(
    String path, {
    required String token,
    required Map<String, dynamic> data,
  }) => _post(
    path,
    data: data,
    options: Options(extra: {ApiInterceptor.expectedEmployerToken: token}),
  );

  Future<dynamic> _post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
    Options? options,
  }) async {
    try {
      final response = await _client.post(
        path,
        data: data,
        queryParameters: queryParams,
        options: options,
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiInterceptor.handleDioError(e);
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }

  // ── PUT ────────────────────────────────────────────────
  Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final response = await _client.put(
        path,
        data: data,
        queryParameters: queryParams,
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiInterceptor.handleDioError(e);
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }

  // ── PATCH ──────────────────────────────────────────────
  Future<dynamic> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final response = await _client.patch(
        path,
        data: data,
        queryParameters: queryParams,
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiInterceptor.handleDioError(e);
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }

  // ── DELETE ─────────────────────────────────────────────
  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final response = await _client.delete(
        path,
        data: data,
        queryParameters: queryParams,
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiInterceptor.handleDioError(e);
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }

  // ── Upload (multipart) ─────────────────────────────────
  Future<dynamic> upload(
    String path, {
    required FormData formData,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final response = await _client.post(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
        onSendProgress: onSendProgress,
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiInterceptor.handleDioError(e);
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }
}
