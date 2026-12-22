import 'api_config.dart';
import 'api_service.dart';
import 'premium_models.dart';

/// 503 from any subscription endpoint: feature is switched off on the server.
class PremiumUnavailableException implements Exception {
  final String message;
  const PremiumUnavailableException(this.message);
  @override
  String toString() => message;
}

/// Server answered with `success: false` (422 and friends).
class PremiumApiException implements Exception {
  final String message;
  final int statusCode;
  const PremiumApiException(this.message, this.statusCode);
  @override
  String toString() => message;
}

/// No response from the server (offline, timeout, transport error).
class PremiumNetworkException implements Exception {
  final String message;
  const PremiumNetworkException(this.message);
  @override
  String toString() => message;
}

class PremiumRepository {
  final ApiService _api;

  PremiumRepository({ApiService? apiService})
      : _api = apiService ?? ApiService();

  Future<PremiumPlansData> getPlans() async {
    final data = await _get(ApiConfig.subscriptionPlansEndpoint);
    return PremiumPlansData.fromJson(data);
  }

  Future<PremiumStatus> getCurrent() async {
    final data = await _get(ApiConfig.subscriptionCurrentEndpoint);
    return PremiumStatus.fromJson(data);
  }

  Future<ExpiryAlert> getExpiryAlert() async {
    final data = await _get(ApiConfig.subscriptionExpiryAlertEndpoint);
    return ExpiryAlert.fromJson(data);
  }

  Future<List<PremiumTransaction>> getHistory() async {
    final data = await _get(ApiConfig.subscriptionHistoryEndpoint);
    final raw = data['transactions'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => PremiumTransaction.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Returns `data.status` of the purchase. Retrying the same Razorpay
  /// payment is safe: the server answers with the original purchase.
  Future<({PremiumStatus status, String message})> buy({
    required int planId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
  }) async {
    final result = await _send(
      () => _api.postWithAuthStatus(
        ApiConfig.subscriptionBuyEndpoint,
        body: {
          'plan_id': planId,
          'razorpay_payment_id': razorpayPaymentId,
          'razorpay_order_id': razorpayOrderId,
          'razorpay_signature': razorpaySignature,
        },
      ),
    );
    final data = _dataOf(result);
    final status = data['status'];
    return (
      status: PremiumStatus.fromJson(
        status is Map ? Map<String, dynamic>.from(status) : data,
      ),
      message: result.message,
    );
  }

  Future<Map<String, dynamic>> _get(String endpoint) async {
    final result = await _send(() => _api.getWithAuthStatus(endpoint));
    return _dataOf(result);
  }

  Future<ApiResult> _send(Future<ApiResult> Function() call) async {
    final ApiResult result;
    try {
      result = await call();
    } catch (e) {
      throw PremiumNetworkException(e.toString());
    }
    if (result.statusCode == 503) {
      throw PremiumUnavailableException(result.message);
    }
    if (!result.isSuccess) {
      throw PremiumApiException(result.message, result.statusCode);
    }
    return result;
  }

  Map<String, dynamic> _dataOf(ApiResult result) {
    final data = result.body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}
