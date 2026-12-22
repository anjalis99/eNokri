import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/premium_models.dart';
import '../data/premium_repository.dart';
import '../data/user_storage.dart';
import '../routes/app_pages.dart';
import '../services/location_sync.dart';
import '../services/pending_purchase_store.dart';
import '../utils/app_constants.dart';
import '../utils/app_utils.dart';
import 'account_controller.dart';

/// Arguments for [Routes.premiumSuccess].
class PremiumSuccessArgs {
  final String planName;
  final String? expiresAt;
  final String message;

  const PremiumSuccessArgs({
    required this.planName,
    this.expiresAt,
    this.message = '',
  });
}

class PremiumController extends GetxController {
  final PremiumRepository _repo;
  final ApiService _api;

  PremiumController({PremiumRepository? repository, ApiService? apiService})
      : _repo = repository ?? PremiumRepository(),
        _api = apiService ?? ApiService();

  late final Razorpay _razorpay;

  final plansData = Rxn<PremiumPlansData>();
  final isLoading = false.obs;
  final error = ''.obs;

  /// Any subscription endpoint answered 503.
  final isUnavailable = false.obs;

  final expiryAlert = Rxn<ExpiryAlert>();
  final alertDismissed = false.obs;

  final history = <PremiumTransaction>[].obs;
  final isHistoryLoading = false.obs;
  final historyError = ''.obs;

  final isBuying = false.obs;

  /// `user.subscription` from the last login / profile refresh.
  final subscription = UserSubscriptionSummary.empty.obs;

  PremiumPlan? _checkoutPlan;
  bool _retrying = false;

  List<PremiumPlan> get plans => plansData.value?.plans ?? const [];
  PremiumStatus? get current => plansData.value?.current;

  bool get showExpiryBanner {
    final alert = expiryAlert.value;
    return alert != null &&
        alert.showAlert &&
        alert.alertLevel != 'none' &&
        !alertDismissed.value;
  }

  @override
  void onInit() {
    super.onInit();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    syncFromStorage();
  }

  @override
  void onClose() {
    _razorpay.clear();
    super.onClose();
  }

  void syncFromStorage() {
    subscription.value = UserStorage().subscription;
  }

  // ── Loading ────────────────────────────────────────────────────────────────

  Future<void> loadPlans({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = '';
    }
    try {
      var data = await _repo.getPlans();
      if (data.current == null) {
        try {
          final current = await _repo.getCurrent();
          data = PremiumPlansData(plans: data.plans, current: current);
        } catch (_) {}
      }
      plansData.value = data;
      isUnavailable.value = false;
      error.value = '';
    } on PremiumUnavailableException {
      isUnavailable.value = true;
    } catch (e) {
      final message = _messageOf(e);
      if (plansData.value == null) {
        error.value = message;
      } else if (!silent) {
        AppUtils.showError(message);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadExpiryAlert() async {
    if (!UserStorage().isLoggedIn) return;
    try {
      expiryAlert.value = await _repo.getExpiryAlert();
      isUnavailable.value = false;
    } on PremiumUnavailableException {
      isUnavailable.value = true;
      expiryAlert.value = null;
    } catch (_) {
      // Banner is optional; never block home on it.
    }
  }

  void dismissExpiryAlert() => alertDismissed.value = true;

  Future<void> loadHistory() async {
    isHistoryLoading.value = true;
    historyError.value = '';
    try {
      history.assignAll(await _repo.getHistory());
      isUnavailable.value = false;
    } on PremiumUnavailableException {
      isUnavailable.value = true;
      history.clear();
    } catch (e) {
      historyError.value = _messageOf(e);
    } finally {
      isHistoryLoading.value = false;
    }
  }

  // ── Purchase ───────────────────────────────────────────────────────────────

  /// Opens Razorpay for [plan]. Call after the user confirmed the sheet.
  void startPurchase(PremiumPlan plan) {
    if (isBuying.value || isUnavailable.value || !plan.canPurchase) return;
    final amountPaise = (plan.price * 100).round();
    if (amountPaise <= 0) {
      AppUtils.showError('something_went_wrong'.tr);
      return;
    }

    final storage = UserStorage();
    final contact = storage.mobileDigits.replaceAll(RegExp(r'\D'), '');
    final name = storage.fullName.trim();
    final email = storage.email.trim();

    final options = <String, dynamic>{
      'key': ApiConfig.razorpayKey,
      'amount': amountPaise,
      'currency': 'INR',
      'name': 'OhoEnokri',
      'description': 'premium_razorpay_description'.trParams({
        'name': plan.name,
      }),
      'notes': <String, String>{'plan_id': plan.id.toString()},
      'prefill': <String, String>{
        if (name.isNotEmpty) 'name': name,
        if (contact.length >= 10)
          'contact': contact.substring(contact.length - 10),
        if (email.isNotEmpty) 'email': email,
      },
      'theme': <String, String>{'color': '#2456AE'},
    };

    _checkoutPlan = plan;
    isBuying.value = true;
    try {
      _razorpay.open(options);
    } catch (e) {
      isBuying.value = false;
      _checkoutPlan = null;
      AppUtils.showError(AppUtils.sanitizeErrorMessage(e.toString()));
    }
  }

  void _onPaymentSuccess(PaymentSuccessResponse response) {
    final plan = _checkoutPlan;
    final paymentId = response.paymentId?.trim() ?? '';
    if (plan == null || paymentId.isEmpty) {
      isBuying.value = false;
      _checkoutPlan = null;
      _showCancelled();
      return;
    }

    // No create-order endpoint for seekers, so order/signature can be null.
    final orderId = (response.orderId?.trim().isNotEmpty == true)
        ? response.orderId!.trim()
        : 'order_app_$paymentId';
    final signature = (response.signature?.trim().isNotEmpty == true)
        ? response.signature!.trim()
        : 'app_sig_$paymentId';

    final pending = PendingPurchase(
      planId: plan.id,
      paymentId: paymentId,
      orderId: orderId,
      signature: signature,
      createdAt: DateTime.now().toIso8601String(),
    );
    PendingPurchaseStore.save(pending);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _submitBuy(pending, plan: plan);
    });
  }

  void _onPaymentError(PaymentFailureResponse response) {
    isBuying.value = false;
    _checkoutPlan = null;
    _showCancelled();
  }

  void _onExternalWallet(ExternalWalletResponse response) {}

  void _showCancelled() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppUtils.showWarning('premium_payment_cancelled'.tr);
    });
  }

  Future<void> _submitBuy(PendingPurchase pending, {PremiumPlan? plan}) async {
    isBuying.value = true;
    AppUtils.showLoadingDialog(message: 'premium_activating'.tr);
    try {
      final result = await _repo.buy(
        planId: pending.planId,
        razorpayPaymentId: pending.paymentId,
        razorpayOrderId: pending.orderId,
        razorpaySignature: pending.signature,
      );
      PendingPurchaseStore.clear();
      AppUtils.closeDialog();

      final status = result.status;
      Get.toNamed(
        Routes.premiumSuccess,
        arguments: PremiumSuccessArgs(
          planName: status.plan?.name ?? plan?.name ?? '',
          expiresAt: status.expiresAt,
          message: result.message,
        ),
      );
      refreshAfterPurchase();
    } on PremiumApiException catch (e) {
      AppUtils.closeDialog();
      if (_isFinalRejection(e.statusCode)) {
        PendingPurchaseStore.clear();
        await _showMessageDialog(AppUtils.sanitizeErrorMessage(e.message));
      } else {
        AppUtils.showError(AppUtils.sanitizeErrorMessage(e.message));
      }
    } on PremiumUnavailableException {
      AppUtils.closeDialog();
      isUnavailable.value = true;
      AppUtils.showWarning('premium_coming_soon'.tr);
    } catch (_) {
      AppUtils.closeDialog();
      AppUtils.showWarning('premium_payment_pending_retry'.tr);
    } finally {
      isBuying.value = false;
      _checkoutPlan = null;
    }
  }

  /// Replays a paid-but-unconfirmed purchase (safe: server is idempotent).
  Future<void> retryPendingPurchase() async {
    if (_retrying || isBuying.value || !UserStorage().isLoggedIn) return;
    final pending = PendingPurchaseStore.read();
    if (pending == null) return;
    _retrying = true;
    try {
      final result = await _repo.buy(
        planId: pending.planId,
        razorpayPaymentId: pending.paymentId,
        razorpayOrderId: pending.orderId,
        razorpaySignature: pending.signature,
      );
      PendingPurchaseStore.clear();
      await refreshAfterPurchase();
      AppUtils.showSuccess(
        result.message.isNotEmpty ? result.message : 'premium_now_premium'.tr,
      );
    } on PremiumApiException catch (e) {
      if (_isFinalRejection(e.statusCode)) {
        PendingPurchaseStore.clear();
        AppUtils.showError(AppUtils.sanitizeErrorMessage(e.message));
      }
    } on PremiumUnavailableException {
      isUnavailable.value = true;
    } catch (_) {
      // Still offline / server down: keep pending for the next app open.
    } finally {
      _retrying = false;
    }
  }

  /// Refreshes `GET /profile`, plans and the expiry banner after a purchase.
  Future<void> refreshAfterPurchase() async {
    await Future.wait([
      refreshProfile(),
      loadPlans(silent: true),
      loadExpiryAlert(),
    ]);
  }

  Future<void> refreshProfile() async {
    try {
      final response = await _api.getWithAuth(ApiConfig.profileEndpoint);
      if (response is Map && response['success'] == true) {
        final data = response['data'];
        if (data is Map) {
          LocationSync.mergeAuthOrProfileResponse(
            Map<dynamic, dynamic>.from(data),
          );
        }
      }
    } catch (_) {}
    syncFromStorage();
    if (Get.isRegistered<AccountController>()) {
      Get.find<AccountController>().refreshFromStorage();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// 4xx (except 401) means the server looked at the payment and refused it;
  /// retrying the same payload won't help.
  bool _isFinalRejection(int statusCode) =>
      statusCode >= 400 && statusCode < 500 && statusCode != 401;

  String _messageOf(Object e) {
    if (e is PremiumApiException) {
      return AppUtils.sanitizeErrorMessage(e.message);
    }
    if (e is PremiumNetworkException) {
      return e.message == AppConstants.errorNoInternet
          ? 'no_internet'.tr
          : 'something_went_wrong'.tr;
    }
    return 'something_went_wrong'.tr;
  }

  Future<void> _showMessageDialog(String message) {
    return Get.dialog<void>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Text(message, style: const TextStyle(fontSize: 15)),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text('ok'.tr),
          ),
        ],
      ),
    );
  }
}
