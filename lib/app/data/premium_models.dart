// Seeker Premium subscription models (`/subscriptions/*`).

Map<String, dynamic>? _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

String _str(dynamic v) {
  if (v == null) return '';
  final s = v.toString().trim();
  return s.toLowerCase() == 'null' ? '' : s;
}

String? _strOrNull(dynamic v) {
  final s = _str(v);
  return s.isEmpty ? null : s;
}

int _int(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse(_str(v)) ?? double.tryParse(_str(v))?.toInt() ?? 0;
}

int? _intOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  return int.tryParse(_str(v)) ?? double.tryParse(_str(v))?.toInt();
}

double _double(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(_str(v)) ?? 0;
}

bool _bool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = _str(v).toLowerCase();
  return s == 'true' || s == '1' || s == 'yes';
}

List<String> _stringList(dynamic v) {
  if (v == null) return const [];
  if (v is String) {
    return v
        .split(RegExp(r'[\n\r•|;]+'))
        .map(_str)
        .where((e) => e.isNotEmpty)
        .toList();
  }
  if (v is! List) return const [];
  return v
      .map((e) => e is Map
          ? _str(e['name'] ??
              e['label'] ??
              e['title'] ??
              e['text'] ??
              e['benefit'] ??
              e['description'])
          : _str(e))
      .where((e) => e.isNotEmpty)
      .toList();
}

DateTime? parsePremiumDate(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  return DateTime.tryParse(value.trim())?.toLocal();
}

class PremiumPlan {
  final int id;
  final String name;
  final double price;
  final String formattedPrice;
  final int validityDays;
  final String durationLabel;
  final List<String> benefits;
  final String description;
  final bool isFree;
  final bool isCurrent;
  final bool canPurchase;
  final String purchaseMessage;

  const PremiumPlan({
    required this.id,
    required this.name,
    required this.price,
    required this.formattedPrice,
    required this.validityDays,
    required this.durationLabel,
    required this.benefits,
    this.description = '',
    required this.isFree,
    required this.isCurrent,
    required this.canPurchase,
    required this.purchaseMessage,
  });

  List<String> get displayBenefits => benefits;

  factory PremiumPlan.fromJson(Map<String, dynamic> json) {
    var benefits = _stringList(json['benefits']);
    if (benefits.isEmpty) {
      benefits = _stringList(
        json['plan_benefits'] ??
            json['benefit_list'] ??
            json['highlights'] ??
            json['features_list'] ??
            json['features'],
      );
    }
    final description = _str(
      json['description'] ??
          json['plan_description'] ??
          json['details'] ??
          json['about'],
    );
    if (benefits.isEmpty && description.contains('\n')) {
      benefits = _stringList(description);
    }
    return PremiumPlan(
      id: _int(json['id']),
      name: _str(json['name']),
      price: _double(json['price']),
      formattedPrice: _str(json['formatted_price']),
      validityDays: _int(json['validity_days']),
      durationLabel: _str(json['duration_label']),
      benefits: benefits,
      description:
          benefits.isNotEmpty && description.contains('\n') ? '' : description,
      isFree: _bool(json['is_free']),
      isCurrent: _bool(json['is_current']),
      canPurchase: _bool(json['can_purchase']),
      purchaseMessage: _str(json['purchase_message']),
    );
  }
}

class PremiumSubscriptionInfo {
  final String? startDate;
  final String? endDate;
  final int? daysRemaining;
  final String? transactionId;

  const PremiumSubscriptionInfo({
    this.startDate,
    this.endDate,
    this.daysRemaining,
    this.transactionId,
  });

  factory PremiumSubscriptionInfo.fromJson(Map<String, dynamic> json) {
    return PremiumSubscriptionInfo(
      startDate: _strOrNull(json['start_date']),
      endDate: _strOrNull(json['end_date']),
      daysRemaining: _intOrNull(json['days_remaining']),
      transactionId: _strOrNull(json['transaction_id']),
    );
  }
}

class PremiumStatus {
  final bool hasActivePlan;
  final bool isPremium;
  final PremiumSubscriptionInfo? subscription;
  final PremiumPlan? plan;
  final String? expiresAt;
  final int? daysRemaining;
  final String message;

  const PremiumStatus({
    required this.hasActivePlan,
    required this.isPremium,
    this.subscription,
    this.plan,
    this.expiresAt,
    this.daysRemaining,
    this.message = '',
  });

  factory PremiumStatus.fromJson(Map<String, dynamic> json) {
    final sub = _map(json['subscription']);
    final plan = _map(json['plan']);
    final parsedSub =
        sub != null ? PremiumSubscriptionInfo.fromJson(sub) : null;
    return PremiumStatus(
      hasActivePlan: _bool(json['has_active_plan']),
      isPremium: _bool(json['is_premium']),
      subscription: parsedSub,
      plan: plan != null ? PremiumPlan.fromJson(plan) : null,
      expiresAt: _strOrNull(json['expires_at']) ?? parsedSub?.endDate,
      daysRemaining:
          _intOrNull(json['days_remaining']) ?? parsedSub?.daysRemaining,
      message: _str(json['message']),
    );
  }
}

class PremiumPlansData {
  final List<PremiumPlan> plans;
  final PremiumStatus? current;

  const PremiumPlansData({required this.plans, this.current});

  factory PremiumPlansData.fromJson(Map<String, dynamic> json) {
    final rawPlans = json['plans'];
    final current = _map(json['current']);
    return PremiumPlansData(
      plans: rawPlans is List
          ? rawPlans
              .whereType<Map>()
              .map((e) => PremiumPlan.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      current: current != null ? PremiumStatus.fromJson(current) : null,
    );
  }
}

class ExpiryAlert {
  final bool showAlert;
  final String alertLevel;
  final String title;
  final String message;
  final int? daysRemaining;
  final String? expiresAt;
  final String? planName;

  const ExpiryAlert({
    required this.showAlert,
    required this.alertLevel,
    required this.title,
    required this.message,
    this.daysRemaining,
    this.expiresAt,
    this.planName,
  });

  bool get isCritical => alertLevel == 'critical';

  factory ExpiryAlert.fromJson(Map<String, dynamic> json) {
    return ExpiryAlert(
      showAlert: _bool(json['show_alert']),
      alertLevel: _str(json['alert_level']).toLowerCase(),
      title: _str(json['title']),
      message: _str(json['message']),
      daysRemaining: _intOrNull(json['days_remaining']),
      expiresAt: _strOrNull(json['expires_at']),
      planName: _strOrNull(json['plan_name']),
    );
  }
}

class PremiumTransaction {
  final String transactionId;
  final String planName;
  final double amount;
  final String currency;
  final String paymentStatus;
  final String? paidAt;
  final String? expiresAt;
  final String? createdAt;

  const PremiumTransaction({
    required this.transactionId,
    required this.planName,
    required this.amount,
    required this.currency,
    required this.paymentStatus,
    this.paidAt,
    this.expiresAt,
    this.createdAt,
  });

  factory PremiumTransaction.fromJson(Map<String, dynamic> json) {
    return PremiumTransaction(
      transactionId: _str(json['transaction_id']),
      planName: _str(json['plan_name']),
      amount: _double(json['amount']),
      currency: _str(json['currency']).isEmpty ? 'INR' : _str(json['currency']),
      paymentStatus: _str(json['payment_status']).toLowerCase(),
      paidAt: _strOrNull(json['paid_at']),
      expiresAt: _strOrNull(json['expires_at']),
      createdAt: _strOrNull(json['created_at']),
    );
  }
}

/// `user.subscription` from login / `GET /profile`.
class UserSubscriptionSummary {
  final bool isPremium;
  final String? premiumBadge;
  final String? planName;
  final String? expiresAt;

  const UserSubscriptionSummary({
    this.isPremium = false,
    this.premiumBadge,
    this.planName,
    this.expiresAt,
  });

  static const empty = UserSubscriptionSummary();

  factory UserSubscriptionSummary.fromJson(Map<String, dynamic> json) {
    return UserSubscriptionSummary(
      isPremium: _bool(json['is_premium']),
      premiumBadge: _strOrNull(json['premium_badge']),
      planName: _strOrNull(json['plan_name']),
      expiresAt: _strOrNull(json['expires_at']),
    );
  }
}
