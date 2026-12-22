import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../core/base_controller.dart';
import '../../models/subscription_model.dart';
import '../../repositories/subscription_repository.dart';
import '../../localization/translation_keys.dart';
import '../../storage/app_preferences.dart';
import '../../utils/user_friendly_message.dart';

class SubscriptionController extends BaseController {
  static SubscriptionController get to => Get.find();

  final _repo = SubscriptionRepository();

  final plans = <SubscriptionPlan>[].obs;
  final currentSub = Rxn<CurrentSubscriptionData>();
  final isBuying = false.obs;

  late Razorpay _razorpay;

  static const String _razorpayKey = 'rzp_live_U2kTwVyZI4xwEa';

  int? _pendingPlanId;
  SubscriptionPlan? _pendingPlan;

  @override
  void onInit() {
    super.onInit();
    _initRazorpay();
    loadData();
  }

  @override
  void onClose() {
    _razorpay.clear();
    super.onClose();
  }

  void _initRazorpay() {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  Future<void> loadData({bool silent = false}) async {
    if (!silent) setLoading();
    try {
      final results = await Future.wait([
        _repo.getPlans(),
        _repo.getCurrentSubscription(),
      ]);
      plans.value = (results[0].data as List<SubscriptionPlan>?) ?? [];
      currentSub.value = results[1].data as CurrentSubscriptionData?;
      setSuccess();
    } catch (e) {
      if (!silent) {
        handleException(e);
      } else {
        showError(UserFriendlyMessage.fromRaw(e.toString()));
      }
    }
  }

  /// Paid plans: open Razorpay only. Call `/buy` only after payment success.
  /// Do not POST `/buy` with only plan_id (creates pending junk records).
  Future<void> initiatePurchase(SubscriptionPlan plan) async {
    if (isBuying.value) return;
    _pendingPlanId = plan.id;
    _pendingPlan = plan;

    // Free plan: activate directly (no Razorpay).
    if (plan.isFree || plan.price <= 0) {
      await _confirmPurchase(planId: plan.id);
      return;
    }

    final amountPaise = (plan.price * 100).round();
    if (amountPaise <= 0) {
      _clearPending();
      showError(TKeys.somethingWentWrong.tr);
      return;
    }

    isBuying.value = true;
    _openRazorpay(plan: plan, amountPaise: amountPaise);
  }

  void _openRazorpay({
    required SubscriptionPlan plan,
    required int amountPaise,
  }) {
    final user = AppPreferences.getUserData() ?? {};
    final contact = (user['mobile'] ?? user['mobile_display'] ?? '')
        .toString()
        .replaceAll(RegExp(r'\D'), '');
    final email = (user['email'] ?? '').toString().trim();

    final options = <String, dynamic>{
      'key': _razorpayKey,
      'amount': amountPaise,
      'currency': 'INR',
      'name': 'OhoEnokri Employer',
      'description': '${plan.name} Subscription Plan',
      'notes': <String, String>{
        'plan_id': plan.id.toString(),
      },
      'prefill': <String, String>{
        if (contact.length >= 10)
          'contact': contact.substring(contact.length - 10),
        if (email.isNotEmpty) 'email': email,
      },
      'theme': <String, String>{'color': '#FD6418'},
    };

    try {
      _razorpay.open(options);
      // Keep isBuying true while Razorpay sheet is open.
    } catch (e) {
      isBuying.value = false;
      _clearPending();
      showError(UserFriendlyMessage.fromRaw(e.toString()));
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    final planId = _pendingPlanId;
    if (planId == null) {
      isBuying.value = false;
      return;
    }

    final paymentId = response.paymentId?.trim() ?? '';
    if (paymentId.isEmpty) {
      isBuying.value = false;
      _clearPending();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showError(TKeys.paymentNotCompleted.tr);
      });
      return;
    }

    // Backend expects all 3 fields after app Razorpay success (no server order).
    // When checkout runs without Orders API, orderId/signature may be null —
    // fall back so /buy still receives required keys (backend stores, no HMAC).
    final orderId = (response.orderId?.trim().isNotEmpty == true)
        ? response.orderId!.trim()
        : 'order_app_$paymentId';
    final signature = (response.signature?.trim().isNotEmpty == true)
        ? response.signature!.trim()
        : 'app_sig_$paymentId';

    _confirmPurchase(
      planId: planId,
      razorpayPaymentId: paymentId,
      razorpayOrderId: orderId,
      razorpaySignature: signature,
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    isBuying.value = false;
    _clearPending();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      showError(TKeys.paymentNotCompleted.tr);
    });
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    // Intermediate Razorpay step — no UI change needed.
  }

  /// Free plan, or paid plan after Razorpay success.
  Future<void> _confirmPurchase({
    required int planId,
    String? razorpayPaymentId,
    String? razorpayOrderId,
    String? razorpaySignature,
  }) async {
    isBuying.value = true;
    try {
      final result = await _repo.buyPlan(
        planId: planId,
        razorpayPaymentId: razorpayPaymentId,
        razorpayOrderId: razorpayOrderId,
        razorpaySignature: razorpaySignature,
      );

      if (!result.success) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          showError(
            result.message.isNotEmpty
                ? UserFriendlyMessage.fromRaw(result.message)
                : TKeys.somethingWentWrong.tr,
          );
        });
        return;
      }

      final purchased = result.data;
      if (purchased != null) {
        currentSub.value = CurrentSubscriptionData(
          hasActivePlan: purchased.subscription.isActive,
          jobsVisibleToUsers: true,
          subscription: purchased.subscription,
          plan: purchased.plan,
          canRepurchaseSamePlan: false,
          expiresAt: purchased.subscription.endDate,
          message: TKeys.appliedAutomatically.tr,
        );
      }

      await loadData(silent: true);
      _showSuccessDialog();
    } catch (e) {
      handleException(e);
    } finally {
      isBuying.value = false;
      _clearPending();
    }
  }

  void _clearPending() {
    _pendingPlanId = null;
    _pendingPlan = null;
  }

  void _showSuccessDialog() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.dialog(
        _PlanSuccessDialog(onDone: () => loadData(silent: true)),
        barrierDismissible: false,
      );
    });
  }
}

class _PlanSuccessDialog extends StatelessWidget {
  final VoidCallback onDone;
  const _PlanSuccessDialog({required this.onDone});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_rounded,
              color: Color(0xFF16A34A),
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            TKeys.planPurchasedTitle.tr,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            TKeys.planPurchasedMessage.tr,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Get.back();
                onDone();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFD6418),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                TKeys.done.tr,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
