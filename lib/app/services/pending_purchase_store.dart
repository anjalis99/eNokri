import 'package:get_storage/get_storage.dart';

import '../data/user_storage.dart';

/// A Razorpay payment that succeeded but whose `/subscriptions/buy` call
/// has not been confirmed yet.
class PendingPurchase {
  final int planId;
  final String paymentId;
  final String orderId;
  final String signature;
  final String createdAt;

  const PendingPurchase({
    required this.planId,
    required this.paymentId,
    required this.orderId,
    required this.signature,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'plan_id': planId,
        'razorpay_payment_id': paymentId,
        'razorpay_order_id': orderId,
        'razorpay_signature': signature,
        'created_at': createdAt,
      };

  factory PendingPurchase.fromJson(Map<String, dynamic> json) {
    return PendingPurchase(
      planId: (json['plan_id'] as num?)?.toInt() ?? 0,
      paymentId: json['razorpay_payment_id']?.toString() ?? '',
      orderId: json['razorpay_order_id']?.toString() ?? '',
      signature: json['razorpay_signature']?.toString() ?? '',
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

/// Survives logout and app restarts so a paid-but-unconfirmed purchase is
/// retried on next launch. Keyed by user id.
class PendingPurchaseStore {
  PendingPurchaseStore._();

  static const _prefix = 'pending_premium_purchase_';
  static final _box = GetStorage();

  static String? _key() {
    final id = UserStorage().userId.trim();
    return id.isEmpty ? null : '$_prefix$id';
  }

  static void save(PendingPurchase purchase) {
    final key = _key();
    if (key == null) return;
    _box.write(key, purchase.toJson());
  }

  static PendingPurchase? read() {
    final key = _key();
    if (key == null) return null;
    final raw = _box.read(key);
    if (raw is! Map) return null;
    final purchase = PendingPurchase.fromJson(Map<String, dynamic>.from(raw));
    if (purchase.planId <= 0 || purchase.paymentId.isEmpty) return null;
    return purchase;
  }

  static void clear() {
    final key = _key();
    if (key == null) return;
    _box.remove(key);
  }
}
