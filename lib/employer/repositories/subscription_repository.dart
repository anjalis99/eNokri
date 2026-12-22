import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/common_response_model.dart';
import '../models/subscription_model.dart';
import '../network/api_exception.dart';
export '../models/subscription_model.dart' show CreateOrderData;

class SubscriptionRepository extends BaseRepository {
  Future<CommonResponseModel<List<SubscriptionPlan>>> getPlans() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.subscriptionPlans);
      final json = res as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>? ?? {};
      final plans = (data['plans'] as List<dynamic>? ?? [])
          .map((e) => SubscriptionPlan.fromJson(e as Map<String, dynamic>))
          .toList();
      return CommonResponseModel<List<SubscriptionPlan>>(
        success: json['success'] as bool? ?? false,
        message: json['message'] as String? ?? '',
        data: plans,
      );
    });
  }

  Future<CommonResponseModel<CurrentSubscriptionData>> getCurrentSubscription() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.currentSubscription);
      final json = res as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      return CommonResponseModel<CurrentSubscriptionData>(
        success: json['success'] as bool? ?? false,
        message: json['message'] as String? ?? '',
        data: data != null ? CurrentSubscriptionData.fromJson(data) : null,
      );
    });
  }

  /// Creates a Razorpay order. Tries several paths because some API builds
  /// only expose `/buy` or `/order` (not `/create-order`).
  Future<CommonResponseModel<CreateOrderData>> createOrder({
    required int planId,
  }) {
    return safeApiCall(() async {
      final endpoints = <String>[
        ApiConstants.createSubscriptionOrder,
        ApiConstants.subscriptionOrder,
        ApiConstants.subscriptionCheckout,
        ApiConstants.buySubscription,
      ];

      ApiException? lastNotFound;
      Object? lastError;

      for (final path in endpoints) {
        try {
          final res = await client.post(
            path,
            data: {
              'plan_id': planId,
              // Hints some backends use to return checkout/order payload.
              'initiate_payment': true,
              'payment_gateway': 'razorpay',
            },
          );
          final json = Map<String, dynamic>.from(res as Map);
          final data = _extractOrderMap(json);
          if (data == null) {
            lastError = 'Empty order payload from $path';
            continue;
          }
          final order = CreateOrderData.fromJson(data);
          if (order.orderId.isEmpty) {
            lastError = 'Missing order_id from $path';
            continue;
          }
          return CommonResponseModel<CreateOrderData>(
            success: json['success'] as bool? ?? true,
            message: (json['message'] ?? '').toString(),
            data: order,
          );
        } on ApiException catch (e) {
          lastError = e;
          // Route missing → try next endpoint.
          if (e.statusCode == 404 || e.type == ApiExceptionType.notFound) {
            lastNotFound = e;
            continue;
          }
          rethrow;
        }
      }

      if (lastNotFound != null) throw lastNotFound;
      if (lastError is ApiException) throw lastError!;
      throw ApiException.unknown(
        lastError?.toString() ??
            'Unable to create payment order. Please try again.',
      );
    });
  }

  Map<String, dynamic>? _extractOrderMap(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      // Nested shapes: data.razorpay / data.order / data.checkout
      for (final key in ['razorpay', 'order', 'checkout', 'payment']) {
        final nested = map[key];
        if (nested is Map) {
          final nestedMap = Map<String, dynamic>.from(nested);
          if (_hasOrderId(nestedMap)) {
            return {
              ...map,
              ...nestedMap,
            };
          }
        }
      }
      if (_hasOrderId(map) || map.containsKey('amount')) return map;
    }
    // Some APIs put order fields at top-level next to success.
    if (_hasOrderId(json)) return json;
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  bool _hasOrderId(Map<String, dynamic> map) {
    final id = map['order_id'] ??
        map['razorpay_order_id'] ??
        map['razorpayOrderId'];
    return id != null && id.toString().trim().isNotEmpty;
  }

  /// Activate plan. For paid plans call only after Razorpay success with:
  /// plan_id + razorpay_payment_id + razorpay_order_id + razorpay_signature.
  Future<CommonResponseModel<BuySubscriptionData>> buyPlan({
    required int planId,
    String? razorpayPaymentId,
    String? razorpayOrderId,
    String? razorpaySignature,
  }) {
    return safeApiCall(() async {
      final body = <String, dynamic>{
        'plan_id': planId,
        if (razorpayPaymentId != null && razorpayPaymentId.isNotEmpty)
          'razorpay_payment_id': razorpayPaymentId,
        if (razorpayOrderId != null && razorpayOrderId.isNotEmpty)
          'razorpay_order_id': razorpayOrderId,
        if (razorpaySignature != null && razorpaySignature.isNotEmpty)
          'razorpay_signature': razorpaySignature,
      };
      final res = await client.post(
        ApiConstants.buySubscription,
        data: body,
      );
      final json = res as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      return CommonResponseModel<BuySubscriptionData>(
        success: json['success'] as bool? ?? false,
        message: json['message'] as String? ?? '',
        data: data != null ? BuySubscriptionData.fromJson(data) : null,
      );
    });
  }
}
