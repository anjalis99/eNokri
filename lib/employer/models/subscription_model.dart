class SubscriptionFeatures {
  final String durationLabel;
  final int jobPosts;
  final int featuredJobs;
  final int resumeViews;

  const SubscriptionFeatures({
    required this.durationLabel,
    required this.jobPosts,
    required this.featuredJobs,
    required this.resumeViews,
  });

  factory SubscriptionFeatures.fromJson(Map<String, dynamic> json) {
    return SubscriptionFeatures(
      durationLabel: json['duration_label'] as String? ?? '',
      jobPosts: json['job_posts'] as int? ?? 0,
      featuredJobs: json['featured_jobs'] as int? ?? 0,
      resumeViews: json['resume_views'] as int? ?? 0,
    );
  }
}

class SubscriptionPlan {
  final int id;
  final String name;
  final double price;
  final String formattedPrice;
  final int validityDays;
  final String durationLabel;
  final SubscriptionFeatures features;
  final bool isFree;
  final String status;
  final bool canPurchase;
  final String? purchaseMessage;
  final List<String> benefits;
  final String description;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.price,
    required this.formattedPrice,
    required this.validityDays,
    required this.durationLabel,
    required this.features,
    required this.isFree,
    required this.status,
    required this.canPurchase,
    this.purchaseMessage,
    this.benefits = const [],
    this.description = '',
  });

  /// Admin-edited benefits for UI (falls back to feature counts when empty).
  List<String> get displayBenefits {
    if (benefits.isNotEmpty) return benefits;
    final derived = <String>[];
    if (features.jobPosts > 0) {
      derived.add('${features.jobPosts} job posts');
    }
    if (features.featuredJobs > 0) {
      derived.add('${features.featuredJobs} featured jobs');
    }
    if (features.resumeViews > 0) {
      derived.add('${features.resumeViews} resume views');
    }
    return derived;
  }

  /// Admin-edited `benefits` / related fields: list, maps, or newline text.
  static List<String> _parseBenefits(dynamic value) {
    if (value == null) return const [];
    if (value is String) {
      return value
          .split(RegExp(r'[\n\r•|;]+'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
          .toList();
    }
    if (value is! List) return const [];
    return value
        .map((e) {
          if (e is Map) {
            return (e['name'] ??
                    e['label'] ??
                    e['title'] ??
                    e['text'] ??
                    e['benefit'] ??
                    e['description'] ??
                    '')
                .toString()
                .trim();
          }
          return e?.toString().trim() ?? '';
        })
        .where((e) => e.isNotEmpty && e.toLowerCase() != 'null')
        .toList();
  }

  static String _parseDescription(Map<String, dynamic> json) {
    final raw = json['description'] ??
        json['plan_description'] ??
        json['details'] ??
        json['about'];
    if (raw == null) return '';
    final text = raw.toString().trim();
    return text.toLowerCase() == 'null' ? '' : text;
  }

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final features = SubscriptionFeatures.fromJson(
      json['features'] as Map<String, dynamic>? ?? {},
    );
    var benefits = _parseBenefits(json['benefits']);
    if (benefits.isEmpty) {
      benefits = _parseBenefits(
        json['plan_benefits'] ??
            json['benefit_list'] ??
            json['highlights'] ??
            json['features_list'],
      );
    }
    // Some admins put bullet benefits inside description.
    final description = _parseDescription(json);
    if (benefits.isEmpty && description.contains('\n')) {
      benefits = _parseBenefits(description);
    }
    return SubscriptionPlan(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      formattedPrice: json['formatted_price'] as String? ?? '',
      validityDays: json['validity_days'] as int? ?? 0,
      durationLabel: json['duration_label'] as String? ?? '',
      features: features,
      isFree: json['is_free'] as bool? ?? false,
      status: json['status'] as String? ?? 'active',
      canPurchase: json['can_purchase'] as bool? ?? false,
      purchaseMessage: json['purchase_message'] as String?,
      benefits: benefits,
      description: benefits.isNotEmpty && description.contains('\n')
          ? ''
          : description,
    );
  }
}

class SubscriptionDetail {
  final int id;
  final int planId;
  final double amount;
  final String startDate;
  final String endDate;
  final String paymentStatus;
  final String transactionId;
  final bool isActive;
  final bool isFree;
  final int daysRemaining;

  const SubscriptionDetail({
    required this.id,
    required this.planId,
    required this.amount,
    required this.startDate,
    required this.endDate,
    required this.paymentStatus,
    required this.transactionId,
    required this.isActive,
    required this.isFree,
    required this.daysRemaining,
  });

  factory SubscriptionDetail.fromJson(Map<String, dynamic> json) {
    return SubscriptionDetail(
      id: json['id'] as int? ?? 0,
      planId: json['plan_id'] as int? ?? 0,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      startDate: json['start_date'] as String? ?? '',
      endDate: json['end_date'] as String? ?? '',
      paymentStatus: json['payment_status'] as String? ?? '',
      transactionId: json['transaction_id'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? false,
      isFree: json['is_free'] as bool? ?? false,
      daysRemaining: json['days_remaining'] as int? ?? 0,
    );
  }
}

class CurrentSubscriptionData {
  final bool hasActivePlan;
  final bool jobsVisibleToUsers;
  final SubscriptionDetail? subscription;
  final SubscriptionPlan? plan;
  final bool canRepurchaseSamePlan;
  final String? expiresAt;
  final String message;

  const CurrentSubscriptionData({
    required this.hasActivePlan,
    required this.jobsVisibleToUsers,
    this.subscription,
    this.plan,
    required this.canRepurchaseSamePlan,
    this.expiresAt,
    required this.message,
  });

  factory CurrentSubscriptionData.fromJson(Map<String, dynamic> json) {
    final subJson = json['subscription'] as Map<String, dynamic>?;
    final planJson = json['plan'] as Map<String, dynamic>?;
    return CurrentSubscriptionData(
      hasActivePlan: json['has_active_plan'] as bool? ?? false,
      jobsVisibleToUsers: json['jobs_visible_to_users'] as bool? ?? false,
      subscription: subJson != null ? SubscriptionDetail.fromJson(subJson) : null,
      plan: planJson != null ? SubscriptionPlan.fromJson(planJson) : null,
      canRepurchaseSamePlan: json['can_repurchase_same_plan'] as bool? ?? false,
      expiresAt: json['expires_at'] as String?,
      message: json['message'] as String? ?? '',
    );
  }
}

class CreateOrderData {
  final String orderId;
  final int amount;
  final String currency;
  final String? razorpayKey;

  const CreateOrderData({
    required this.orderId,
    required this.amount,
    required this.currency,
    this.razorpayKey,
  });

  factory CreateOrderData.fromJson(Map<String, dynamic> json) {
    final orderId = (json['order_id'] ??
            json['razorpay_order_id'] ??
            json['razorpayOrderId'] ??
            '')
        .toString()
        .trim();

    var amount = (json['amount'] as num?)?.toInt() ??
        (json['amount_paise'] as num?)?.toInt() ??
        0;
    // If API sent rupees (e.g. 999) instead of paise (99900), convert.
    final amountRupees = (json['amount_rupees'] as num?)?.toDouble();
    if (amountRupees != null && amountRupees > 0) {
      amount = (amountRupees * 100).round();
    } else if (amount > 0 && amount < 1000 && json['amount_paise'] == null) {
      // Heuristic: small amounts are usually rupees for subscription plans.
      final asRupees = (json['price'] as num?)?.toDouble();
      if (asRupees != null && asRupees.round() == amount) {
        amount = (asRupees * 100).round();
      }
    }

    return CreateOrderData(
      orderId: orderId,
      amount: amount,
      currency: (json['currency'] ?? 'INR').toString(),
      razorpayKey: (json['razorpay_key'] ??
              json['key'] ??
              json['key_id'] ??
              json['razorpay_key_id'])
          ?.toString(),
    );
  }
}

class BuySubscriptionData {
  final SubscriptionDetail subscription;
  final SubscriptionPlan plan;

  const BuySubscriptionData({
    required this.subscription,
    required this.plan,
  });

  factory BuySubscriptionData.fromJson(Map<String, dynamic> json) {
    return BuySubscriptionData(
      subscription: SubscriptionDetail.fromJson(
        json['subscription'] as Map<String, dynamic>? ?? {},
      ),
      plan: SubscriptionPlan.fromJson(
        json['plan'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

/// Pending checkout info from POST /buy before Razorpay (order_id may be null).
class CheckoutInitData {
  final String? razorpayOrderId;
  final String? transactionId;
  final double amount;
  final String currency;

  const CheckoutInitData({
    this.razorpayOrderId,
    this.transactionId,
    required this.amount,
    required this.currency,
  });

  factory CheckoutInitData.fromJson(Map<String, dynamic> json) {
    final txn = json['transaction'] is Map
        ? Map<String, dynamic>.from(json['transaction'] as Map)
        : <String, dynamic>{};
    final sub = json['subscription'] is Map
        ? Map<String, dynamic>.from(json['subscription'] as Map)
        : <String, dynamic>{};

    final orderId = (txn['razorpay_order_id'] ??
            json['razorpay_order_id'] ??
            json['order_id'])
        ?.toString()
        .trim();
    final txnId = (txn['transaction_id'] ??
            sub['transaction_id'] ??
            json['transaction_id'])
        ?.toString()
        .trim();
    final amount = (txn['amount'] as num?)?.toDouble() ??
        (sub['amount'] as num?)?.toDouble() ??
        (json['amount'] as num?)?.toDouble() ??
        0;

    return CheckoutInitData(
      razorpayOrderId:
          (orderId != null && orderId.isNotEmpty) ? orderId : null,
      transactionId: (txnId != null && txnId.isNotEmpty) ? txnId : null,
      amount: amount,
      currency: (txn['currency'] ?? json['currency'] ?? 'INR').toString(),
    );
  }
}
