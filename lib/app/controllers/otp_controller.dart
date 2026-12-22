import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../routes/app_pages.dart';
import '../services/location_sync.dart';
import '../services/push_notification_service.dart';
import '../utils/mobile_input_utils.dart';
import '../utils/app_utils.dart';
import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';
import '../../shared/auth/otp_sms_retriever.dart';
import '../../shared/auth/pending_otp_session.dart';

class OtpController extends GetxController {
  final RxBool isLoading = false.obs;
  static const int resendCooldown = 60;
  final RxInt timerSeconds = resendCooldown.obs;
  final RxString enteredOtp = ''.obs;
  final RxString errorMessage = ''.obs;

  final RxString phone = ''.obs;
  final RxBool isRegister = false.obs;
  final RxString maskedPhone = ''.obs;
  final RxString otpFromApi = ''.obs;
  Map<String, dynamic> otpData = {};

  // Tracks OTPs replaced by resend — used to warn user about old OTP entry
  final Set<String> _previousOtps = {};
  // Increments each resend to trigger OTP box clear in view
  final RxInt clearTrigger = 0.obs;
  bool _verified = false;
  bool restoredSession = false;

  final pinController = TextEditingController();
  final pinFocus = FocusNode();
  final smsRetriever = OtpSmsRetriever();

  OtpController({ApiService? apiService, Future<String> Function()? authToken})
      : _apiService = apiService ?? ApiService(),
        _authToken = authToken ?? PushNotificationService.tokenForAuth;

  final ApiService _apiService;
  final Future<String> Function() _authToken;
  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    final args = Map<String, dynamic>.from(
      (Get.arguments as Map?) ?? const {},
    );
    // Process death / other-phone OTP wait: restore screen from local session.
    final pending = PendingOtpSession.read();
    var restored = args['restored'] == true;
    if ((args['phone']?.toString() ?? '').isEmpty) {
      if (pending != null && !pending.isEmployer) {
        args.addAll(pending.toUserArgs());
        restored = true;
      }
    } else if (pending != null && !pending.isEmployer) {
      restored = true;
    }
    restoredSession = restored;
    final rawPhone = args['phone']?.toString() ?? '';
    final finalized = MobileInputUtils.finalizeIndianMobile(rawPhone);
    // Never drop a restored number — invalid finalize must not bounce to login
    // (that looks exactly like "app restarted" on Xiaomi/POCO).
    phone.value = finalized.isNotEmpty
        ? finalized
        : rawPhone.replaceAll(RegExp(r'\D'), '');
    final mode = args['isRegister'] ??
        (pending != null && !pending.isEmployer && pending.phone == phone.value
            ? pending.isRegister
            : null);
    if (mode is! bool || phone.value.isEmpty) {
      Future.microtask(() => Get.offAllNamed(Routes.login));
      return;
    }
    isRegister.value = mode;
    otpData = Map<String, dynamic>.from(args['otpData'] ?? {});
    PendingOtpSession.saveUser(
      phone: phone.value,
      isRegister: isRegister.value,
      otpData: otpData,
      // Fresh send from login/register restarts; restore keeps wall-clock.
      restartResendCooldown: !restored,
    );
    PendingOtpSession.flush();

    // Set masked phone from API response or compute fallback
    if (otpData['mobile_masked'] != null) {
      maskedPhone.value = otpData['mobile_masked'].toString();
    } else if (phone.value.length >= 4) {
      maskedPhone.value =
          '+91 *******${phone.value.substring(phone.value.length - 3)}';
    } else {
      maskedPhone.value = '+91 ${phone.value}';
    }

    // OTP from API (for dev/testing visibility)
    if (otpData['otp'] != null) {
      otpFromApi.value = otpData['otp'].toString();
    }

    // Wall-clock cooldown — resume/SMS return must not reset to 60s.
    _startTimer(restart: !restored);
  }

  DateTime? _resendAvailableAt;

  void syncResendTimerFromSession() {
    _startTimer(restart: false);
  }

  void _startTimer({bool restart = true}) {
    if (restart) {
      _resendAvailableAt =
          DateTime.now().add(const Duration(seconds: resendCooldown));
      if (phone.value.isNotEmpty) {
        PendingOtpSession.saveUser(
          phone: phone.value,
          isRegister: isRegister.value,
          otpData: otpData,
          restartResendCooldown: true,
        );
      }
    } else {
      final remaining = PendingOtpSession.remainingResendSeconds();
      _resendAvailableAt = remaining > 0
          ? DateTime.now().add(Duration(seconds: remaining))
          : DateTime.now();
    }
    _tickTimer();
    _timer?.cancel();
    if (timerSeconds.value <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tickTimer());
  }

  void _tickTimer() {
    final at = _resendAvailableAt;
    if (at == null) {
      timerSeconds.value = 0;
      _timer?.cancel();
      return;
    }
    final remaining = at.difference(DateTime.now()).inSeconds;
    timerSeconds.value = remaining > 0 ? remaining : 0;
    if (timerSeconds.value <= 0) {
      _timer?.cancel();
    }
  }

  /// Paste OTP copied from another phone / WhatsApp / SMS.
  Future<void> pasteOtpFromClipboard() async {
    errorMessage.value = '';
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) {
      errorMessage.value = 'please_enter_complete_otp'.tr;
      return;
    }
    final otp = digits.substring(0, 4);
    pinController.text = otp;
    onOtpCompleted(otp);
    PendingOtpSession.flush();
  }

  Future<void> resendOtp() async {
    if (timerSeconds.value > 0) return;
    errorMessage.value = '';
    if (isRegister.value) {
      await _callRegisterResendOtpApi();
    } else {
      await _callLoginResendOtpApi();
    }
  }

  // Signup: POST /auth/mobile/resend-otp
  Future<void> _callRegisterResendOtpApi() async {
    isLoading.value = true;
    try {
      final response = await _apiService.post(
        ApiConfig.resendOtpEndpoint,
        body: {'mobile': phone.value},
      );
      isLoading.value = false;
      _handleResendResponse(response);
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'otp_resend_failed'.tr;
    }
  }

  // Login: POST /auth/login/resend-otp
  Future<void> _callLoginResendOtpApi() async {
    isLoading.value = true;
    try {
      final response = await _apiService.post(
        ApiConfig.loginResendOtpEndpoint,
        body: {'mobile': phone.value},
      );
      isLoading.value = false;
      _handleResendResponse(response);
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'otp_resend_failed'.tr;
    }
  }

  void _handleResendResponse(dynamic response) {
    if (response != null && response is Map && response['success'] == true) {
      final data = response['data'] as Map? ?? {};
      // Save old OTP before replacing so we can detect stale entry
      if (otpFromApi.value.isNotEmpty) {
        _previousOtps.add(otpFromApi.value);
      }
      // Update OTP display with the new OTP from API
      if (data['otp'] != null) {
        otpFromApi.value = data['otp'].toString();
      }
      // Update masked phone if provided
      if (data['mobile_masked'] != null) {
        maskedPhone.value = data['mobile_masked'].toString();
      }
      // Clear entered OTP and trigger input box reset — old OTP expired.
      enteredOtp.value = '';
      pinController.clear();
      clearTrigger.value++;
      otpData = Map<String, dynamic>.from(data);
      PendingOtpSession.saveUser(
        phone: phone.value,
        isRegister: isRegister.value,
        otpData: otpData,
        restartResendCooldown: true,
      );
      PendingOtpSession.flush();
      _startTimer(restart: true);
      final msg = (response['message'] ?? 'otp_resent_success'.tr).toString();
      AppUtils.showSuccess(msg);
    } else if (response != null && response is Map) {
      errorMessage.value =
          (response['message'] ?? 'otp_resend_failed'.tr)
              .toString();
    } else {
      errorMessage.value = 'otp_resend_failed'.tr;
    }
  }

  void onOtpCompleted(String otp) {
    enteredOtp.value = otp;
    errorMessage.value = '';
  }

  void verify() {
    errorMessage.value = '';

    if (enteredOtp.value.isEmpty) {
      errorMessage.value = 'please_enter_otp'.tr;
      return;
    }
    if (enteredOtp.value.length < 4) {
      errorMessage.value = 'please_enter_complete_otp'.tr;
      return;
    }
    if (_previousOtps.contains(enteredOtp.value)) {
      errorMessage.value = 'otp_resent_enter_new'.tr;
      return;
    }
    _callVerifyOtpApi();
  }

  Future<void> _callVerifyOtpApi() async {
    if (isRegister.value) {
      await _callRegisterVerifyOtpApi();
    } else {
      await _callLoginVerifyOtpApi();
    }
  }

  // Register: POST /auth/mobile/verify-otp (multipart)
  Future<void> _callRegisterVerifyOtpApi() async {
    isLoading.value = true;
    try {
      final response = await _apiService.postMultipart(
        ApiConfig.verifyOtpEndpoint,
        fields: {
          'mobile': phone.value,
          'otp': enteredOtp.value,
          'purpose': 'register',
          'fcm_id': await _authToken(),
        },
      );

      isLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        _markVerified();
        AppUtils.showSuccess(
          (response['message'] ?? 'otp_verified'.tr).toString(),
        );
        Get.offAllNamed(
          Routes.createProfile,
          arguments: {
            'phone': phone.value,
            'mobile': data['mobile'] ?? '+91${phone.value}',
            'isRegistered': data['is_registered'] ?? false,
          },
        );
      } else if (response != null && response is Map) {
        errorMessage.value =
            (response['message'] ?? 'invalid_otp'.tr)
                .toString();
      } else {
        errorMessage.value = 'invalid_server_response'.tr;
      }
    } catch (e) {
      isLoading.value = false;
      _handleVerifyError(e);
    }
  }

  // Login: POST /auth/login/verify-otp (JSON)
  Future<void> _callLoginVerifyOtpApi() async {
    isLoading.value = true;
    try {
      // Send mobile as 10-digit (same format as send-otp)
      final response = await _apiService.post(
        ApiConfig.loginVerifyOtpEndpoint,
        body: {
          'mobile': phone.value,
          'otp': enteredOtp.value,
          'fcm_id': await _authToken(),
        },
      );

      isLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};

        LocationSync.mergeAuthOrProfileResponse(
          Map<dynamic, dynamic>.from(data),
        );
        SessionManager.setActive(AccountType.user);
        await LocationSync.ensureServerHasLocation(_apiService);

        _markVerified();
        AppUtils.showSuccess(
          (response['message'] ?? 'login_successful'.tr).toString(),
        );
        Get.offAllNamed(Routes.home);
      } else if (response != null && response is Map) {
        errorMessage.value =
            (response['message'] ?? 'invalid_otp'.tr)
                .toString();
      } else {
        errorMessage.value = 'invalid_server_response'.tr;
      }
    } catch (e) {
      isLoading.value = false;
      _handleVerifyError(e);
    }
  }

  void _handleVerifyError(Object e) {
    final errStr = e.toString();
    if (errStr.contains('No internet')) {
      errorMessage.value = 'no_internet'.tr;
    } else if (errStr.toLowerCase().contains('timeout')) {
      errorMessage.value = 'request_timeout'.tr;
    } else {
      errorMessage.value = 'something_went_wrong'.tr;
    }
  }

  void _markVerified() {
    _verified = true;
    PendingOtpSession.clear();
  }

  /// User left OTP intentionally (back) — don't restore after kill.
  void abandonPendingSession() {
    if (!_verified) PendingOtpSession.clear();
  }

  String get timerDisplay {
    final m = (timerSeconds.value ~/ 60).toString().padLeft(2, '0');
    final s = (timerSeconds.value % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void onClose() {
    _timer?.cancel();
    unawaited(smsRetriever.dispose());
    pinController.dispose();
    pinFocus.dispose();
    super.onClose();
  }
}
