import '../network/api_client.dart';
import '../network/api_exception.dart';

abstract class BaseRepository {
  final ApiClient _client = ApiClient.instance;

  ApiClient get client => _client;

  Future<T> safeApiCall<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException.unknown(e.toString());
    }
  }
}
