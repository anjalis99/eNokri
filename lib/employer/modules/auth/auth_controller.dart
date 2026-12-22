import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../app/services/push_notification_service.dart';
import '../../core/base_controller.dart';
import '../../localization/translation_keys.dart';
import '../../network/api_exception.dart';
import '../../repositories/app_settings_repository.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';
import '../../constants/app_constants.dart';
import '../../utils/helpers.dart';
import '../../utils/profile_sync.dart';
import '../../utils/validators.dart';
import '../../utils/registration_access.dart';
import '../../../core/session/account_type.dart';
import '../../../core/session/session_manager.dart';
import '../../../shared/auth/otp_sms_retriever.dart';
import '../../../shared/auth/pending_otp_session.dart';
import '../../../shared/auth/registration_conflict.dart';
import '../../utils/user_friendly_message.dart';

class EmployerAuthController extends BaseController {
  EmployerAuthController(this.tag, {AuthRepository? repository})
      : _repo = repository ?? AuthRepository();

  /// Each login/signup screen owns its own instance under a unique tag.
  /// A shared instance gets deleted by GetX when the route that created it
  /// is removed (e.g. signup → offAllNamed(login)), disposing [mobileCtrl]
  /// while the new screen is still using it.
  final String tag;

  static const pendingOtpTag = 'employer_auth_otp_pending';

  static EmployerAuthController putFor(State state) {
    final tag = 'employer_auth_${identityHashCode(state)}';
    return Get.put(EmployerAuthController(tag), tag: tag);
  }

  /// Rebuild controller after process death so OTP screen can verify/resend.
  static EmployerAuthController ensureForPendingOtp({
    required String mobile,
    required bool isLogin,
  }) {
    if (Get.isRegistered<EmployerAuthController>(tag: pendingOtpTag)) {
      Get.delete<EmployerAuthController>(tag: pendingOtpTag, force: true);
    }
    final controller = Get.put(
      EmployerAuthController(pendingOtpTag),
      tag: pendingOtpTag,
    );
    controller._hydrateForOtp(mobile: mobile, isLogin: isLogin);
    return controller;
  }

  static EmployerAuthController findByTag(String? tag) {
    if (tag != null &&
        Get.isRegistered<EmployerAuthController>(tag: tag)) {
      return Get.find<EmployerAuthController>(tag: tag);
    }
    final pending = PendingOtpSession.read();
    if (pending != null && pending.isEmployer) {
      return ensureForPendingOtp(
        mobile: pending.phone,
        isLogin: pending.isLogin,
      );
    }
    throw StateError('EmployerAuthController not found for OTP');
  }

  void release() => Get.delete<EmployerAuthController>(tag: tag);

  void _hydrateForOtp({required String mobile, required bool isLogin}) {
    _mobile.value = mobile;
    mobileCtrl.text = mobile;
    _isLogin.value = isLogin;
    _termsAccepted.value = true;
    _otpValue.value = '';
    _otpError.value = '';
    _previousOtp = '';
    // Restore wall-clock cooldown — do NOT reset to 60s after SMS/background.
    _startResendTimer(restart: false);
  }

  final AuthRepository _repo;
  final _profileRepo = ProfileRepository();

  // Form controllers
  final mobileCtrl = TextEditingController();
  final otpCtrl = TextEditingController();
  final smsRetriever = OtpSmsRetriever();
  // formKey is intentionally NOT here — each screen owns its own GlobalKey<FormState>
  // to prevent duplicate-key crashes when both login and signup are on the stack.

  // State
  final _mobile = ''.obs;
  final _isLogin = true.obs;
  final _termsAccepted = false.obs;
  final _otpValue = ''.obs;
  final _resendSeconds = 0.obs;
  final _receivedOtp = ''.obs;  // OTP returned by server (dev only)
  final _otpError = ''.obs;     // inline validation error on OTP screen
  String _previousOtp = '';     // last OTP before a resend

  Timer? _resendTimer;

  String get mobile => _mobile.value;
  bool get isLogin => _isLogin.value;
  bool get termsAccepted => _termsAccepted.value;
  String get otpValue => _otpValue.value;
  int get resendSeconds => _resendSeconds.value;
  bool get canResend => _resendSeconds.value == 0;
  String get receivedOtp => _receivedOtp.value;
  String get otpError => _otpError.value;

  void setTermsAccepted(bool? value) =>
      _termsAccepted.value = value ?? false;

  void setOtpValue(String value) {
    _otpValue.value = value;
    if (_otpError.value.isNotEmpty) _otpError.value = '';
  }

  /// Paste OTP copied from another phone / WhatsApp / SMS.
  Future<void> pasteOtpFromClipboard() async {
    _otpError.value = '';
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length < AppConstants.otpLength) {
      _otpError.value = TKeys.otpIncomplete.tr;
      return;
    }
    final otp = digits.substring(0, AppConstants.otpLength);
    otpCtrl.text = otp;
    setOtpValue(otp);
    PendingOtpSession.flush();
  }

  @override
  void onClose() {
    _resendTimer?.cancel();
    unawaited(smsRetriever.dispose());
    // Dispose after the current frame so EditableText can detach first.
    // Otherwise logout → login races dispose controllers while fields still touch them.
    final mobile = mobileCtrl;
    final otp = otpCtrl;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      mobile.dispose();
      otp.dispose();
    });
    super.onClose();
  }

  // ── Send OTP ───────────────────────────────────────────
  /// Screens must validate their own form BEFORE calling this.
  Future<void> sendLoginOtp() => _sendOtp(isLogin: true);

  Future<void> sendRegistrationOtp() => _sendOtp(isLogin: false);

  Future<void> _sendOtp({required bool isLogin}) async {
    if (isLoading || isClosed) return;
    if (!_termsAccepted.value) {
      showError(TKeys.acceptTermsRequired.tr);
      return;
    }

    _isLogin.value = isLogin;
    final normalized = Validators.normalizeIndianMobile(mobileCtrl.text.trim());
    _mobile.value = normalized ?? mobileCtrl.text.trim();
    if (normalized != null) {
      mobileCtrl.text = normalized;
    }
    // Reset OTP tracking for fresh flow
    _previousOtp = '';
    _otpError.value = '';
    _otpValue.value = '';

    setLoading();
    try {
      final result = isLogin
          ? await _repo.sendLoginOtp(_mobile.value)
          : await _repo.sendRegisterOtp(_mobile.value);
      if (isClosed) return;
      if (!isLogin && registrationRequiresLogin(
        statusCode: result.statusCode,
        data: result.data,
        message: result.message,
      )) {
        await _stopRegistration();
        return;
      }
      setSuccess();
      if (result.success) {
        _receivedOtp.value = result.data?['otp'] as String? ?? '';
        PendingOtpSession.saveEmployer(
          mobile: _mobile.value,
          isLogin: isLogin,
          restartResendCooldown: true,
        );
        PendingOtpSession.flush();
        _startResendTimer(restart: true);
        // Unfocus before route change to avoid EditableText caret
        // callbacks on a detached RenderObject.
        FocusManager.instance.primaryFocus?.unfocus();
        Get.toNamed(
          AppRoutes.otpVerification,
          arguments: {
            'mobile': _mobile.value,
            'isLogin': isLogin,
            'authTag': tag,
          },
        );
      } else {
        showError(
          UserFriendlyMessage.fromRaw(
            result.message,
            isLoginFlow: isLogin,
          ),
        );
      }
    } catch (e) {
      if (isClosed) return;
      if (!isLogin && e is ApiException && registrationRequiresLogin(
        statusCode: e.statusCode,
        data: e.data?['data'],
        message: e.message,
      )) {
        await _stopRegistration();
        return;
      }
      setSuccess();
      if (e is ApiException) {
        showError(
          UserFriendlyMessage.fromException(e, isLoginFlow: isLogin),
        );
      } else {
        showError(TKeys.somethingWentWrong.tr);
      }
    }
  }

  Future<void> _stopRegistration() async {
    _resendTimer?.cancel();
    _resendTimer = null;
    _resendAvailableAt = null;
    _resendSeconds.value = 0;
    _previousOtp = '';
    _receivedOtp.value = '';
    _otpValue.value = '';
    _otpError.value = '';
    _mobile.value = '';
    _termsAccepted.value = false;
    mobileCtrl.clear();
    otpCtrl.clear();
    PendingOtpSession.clearRegistration(isEmployer: true);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      if (await showRegistrationConflict() && !isClosed) {
        Get.offAllNamed(AppRoutes.login);
      }
    } finally {
      if (!isClosed) setIdle();
    }
  }

  // ── Verify OTP ─────────────────────────────────────────
  Future<void> verifyOtp() async {
    if (_otpValue.value.length != AppConstants.otpLength) {
      _otpError.value = TKeys.otpIncomplete.tr;
      return;
    }

    // If user enters the old OTP after a resend
    if (_previousOtp.isNotEmpty && _otpValue.value == _previousOtp) {
      _otpError.value = TKeys.otpResentEnterNew.tr;
      return;
    }

    _otpError.value = '';
    setLoading();
    try {
      if (_isLogin.value) {
        await _verifyLoginOtp();
      } else {
        await _verifyRegisterOtp();
      }
    } catch (e) {
      setSuccess();
      if (e is ApiException) {
        final pending = Helpers.asBool(e.data?['pending_approval']) ||
            Helpers.asBool(e.data?['pending_admin_approval']);
        if (e.statusCode == 403 ||
            e.type == ApiExceptionType.forbidden ||
            pending) {
          _otpError.value = '';
          showInfo(
            UserFriendlyMessage.fromException(
              e,
              isLoginFlow: _isLogin.value,
            ),
          );
          return;
        }
        _otpError.value = UserFriendlyMessage.fromException(
          e,
          isLoginFlow: _isLogin.value,
        );
      } else {
        _otpError.value = TKeys.invalidOtp.tr;
      }
    }
  }

  Future<void> _verifyLoginOtp() async {
    final result = await _repo.verifyLoginOtp(
      mobile: _mobile.value,
      otp: _otpValue.value,
      fcmId: await PushNotificationService.tokenForAuth(),
    );
    setSuccess();
    if (result.success && result.data != null) {
      final data = Map<String, dynamic>.from(result.data!);

      // Pending approval → message only, no login/home.
      if (RegistrationAccess.isLoginBlocked(data)) {
        _otpError.value = '';
        showInfo(
          UserFriendlyMessage.fromRaw(
            result.message,
            isLoginFlow: true,
          ),
        );
        return;
      }

      final token = data['token']?.toString() ?? '';
      final employer = data['employer'] as Map<String, dynamic>?;
      final profileCompleted = data['profile_completed'] as bool?
          ?? (employer?['profile_completed'] as bool?) ?? false;

      if (token.isEmpty) {
        _otpError.value = UserFriendlyMessage.fromRaw(
          result.message,
          isLoginFlow: true,
        );
        if (_otpError.value == TKeys.somethingWentWrong.tr) {
          _otpError.value = TKeys.loginFailed.tr;
        }
        return;
      }

      AppPreferences.saveToken(token);
      AppPreferences.setLoggedIn(true);
      AppPreferences.setProfileComplete(profileCompleted);
      SessionManager.setActive(AccountType.employer);
      if (employer != null) {
        final withPending = ProfileSync.mergePendingRegisterLocation(
          employer,
          mobile: _mobile.value,
        );
        AppPreferences.saveUserData(withPending);
        AppPreferences.saveUserId(employer['id'].toString());
      }
      _otpError.value = '';
      PendingOtpSession.clear();
      final msg = result.message.trim();
      if (msg.isNotEmpty) showSuccess(msg);
      FocusManager.instance.primaryFocus?.unfocus();

      // If register API dropped tehsil, push it now via personal/update.
      await ProfileSync.syncPendingLocationToServer(
        profileRepo: _profileRepo,
        mobile: _mobile.value,
      );

      if (!profileCompleted) {
        Get.offAllNamed(
          AppRoutes.profileSetup,
          arguments: {'mobile': _mobile.value},
        );
      } else {
        Get.offAllNamed(AppRoutes.main);
      }
    } else {
      _otpError.value = UserFriendlyMessage.fromRaw(
        result.message,
        isLoginFlow: true,
      );
      if (_otpError.value == TKeys.somethingWentWrong.tr) {
        _otpError.value = TKeys.invalidOtp.tr;
      }
    }
  }

  Future<void> _verifyRegisterOtp() async {
    final result = await _repo.verifyRegisterOtp(
      mobile: _mobile.value,
      otp: _otpValue.value,
      fcmId: await PushNotificationService.tokenForAuth(),
    );
    setSuccess();
    if (result.success && result.data != null) {
      final data = result.data!;
      final token = data['token'] as String? ?? '';
      final employer = data['employer'] as Map<String, dynamic>?;
      final profileCompleted = data['profile_completed'] as bool?
          ?? (employer?['profile_completed'] as bool?) ?? false;
      final canCompleteProfile = data['can_complete_profile'] as bool? ?? false;

      if (token.isNotEmpty || canCompleteProfile) {
        _otpError.value = '';
        PendingOtpSession.clear();
        if (token.isNotEmpty) {
          AppPreferences.saveToken(token);
          AppPreferences.setLoggedIn(true);
          AppPreferences.setProfileComplete(profileCompleted);
          SessionManager.setActive(AccountType.employer);
          if (employer != null) {
            AppPreferences.saveUserData(
              ProfileSync.normalizeLocationFields(employer),
            );
            AppPreferences.saveUserId(employer['id'].toString());
          }
        }
        // App-side message (ignore API "Please complete your profile").
        showSuccess(TKeys.otpVerifiedSuccessfully.tr);
        FocusManager.instance.primaryFocus?.unfocus();
        // Signup → profile form (city / tehsil), not home.
        if (!profileCompleted || canCompleteProfile) {
          Get.offAllNamed(
            AppRoutes.profileSetup,
            arguments: {'mobile': _mobile.value},
          );
        } else {
          Get.offAllNamed(AppRoutes.main);
        }
      } else {
        _otpError.value = UserFriendlyMessage.fromRaw(result.message);
        if (_otpError.value == TKeys.somethingWentWrong.tr) {
          _otpError.value = TKeys.invalidOtp.tr;
        }
      }
    } else {
      _otpError.value = UserFriendlyMessage.fromRaw(result.message);
      if (_otpError.value == TKeys.somethingWentWrong.tr) {
        _otpError.value = TKeys.invalidOtp.tr;
      }
    }
  }

  // ── Resend OTP ─────────────────────────────────────────
  Future<void> resendOtp() async {
    if (!canResend || _mobile.value.isEmpty || isClosed) return;
    try {
      final result = _isLogin.value
          ? await _repo.resendLoginOtp(_mobile.value)
          : await _repo.resendRegisterOtp(_mobile.value);
      if (result.success) {
        // Track previous OTP so we can warn if user enters it again
        if (_receivedOtp.value.isNotEmpty) _previousOtp = _receivedOtp.value;
        _receivedOtp.value = result.data?['otp'] as String? ?? '';
        _otpError.value = '';
        // Old OTP no longer valid — clear boxes; user must enter new OTP.
        _otpValue.value = '';
        otpCtrl.clear();
        PendingOtpSession.saveEmployer(
          mobile: _mobile.value,
          isLogin: _isLogin.value,
          restartResendCooldown: true,
        );
        PendingOtpSession.flush();
        _startResendTimer(restart: true);
        showSuccess('OTP resent successfully.');
      } else {
        showError(
          UserFriendlyMessage.fromRaw(
            result.message,
            isLoginFlow: _isLogin.value,
          ),
        );
      }
    } catch (e) {
      if (e is ApiException) {
        showError(
          UserFriendlyMessage.fromException(
            e,
            isLoginFlow: _isLogin.value,
          ),
        );
      } else {
        showError(TKeys.somethingWentWrong.tr);
      }
    }
  }

  DateTime? _resendAvailableAt;

  /// Sync countdown from persisted wall-clock end (call on app resume).
  void syncResendTimerFromSession() {
    _startResendTimer(restart: false);
  }

  void _startResendTimer({bool restart = true}) {
    if (restart) {
      _resendAvailableAt = DateTime.now().add(
        const Duration(seconds: AppConstants.otpResendSeconds),
      );
    } else {
      final remaining = PendingOtpSession.remainingResendSeconds();
      _resendAvailableAt = remaining > 0
          ? DateTime.now().add(Duration(seconds: remaining))
          : DateTime.now();
    }
    _tickResendTimer();
    _resendTimer?.cancel();
    if (_resendSeconds.value <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _tickResendTimer();
    });
  }

  void _tickResendTimer() {
    final at = _resendAvailableAt;
    if (at == null) {
      _resendSeconds.value = 0;
      _resendTimer?.cancel();
      return;
    }
    final remaining = at.difference(DateTime.now()).inSeconds;
    _resendSeconds.value = remaining > 0 ? remaining : 0;
    if (_resendSeconds.value <= 0) {
      _resendTimer?.cancel();
    }
  }

  String get resendTimerText {
    final s = _resendSeconds.value;
    final mm = (s ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  // ── Legal pages (Terms / Privacy) ──────────────────────
  // Cached so repeated taps don't re-hit the API.
  final _legalPages = <String, Map<String, dynamic>>{};
  bool _legalFetching = false;
  bool _legalFetched = false;

  /// Opens a legal page (Terms, Privacy) via StaticPageScreen with
  /// dynamic title/content fetched from the settings API.
  Future<void> openLegalPage({
    required String pageKey,
    required String pageTitle,
  }) async {
    if (_legalFetching) return; // ignore double taps while loading

    if (!_legalFetched) {
      _legalFetching = true;
      _showBlockingLoader();
      try {
        final data = await AppSettingsRepository.instance.getSettings();
        final legal = data['legal'] as Map?;
        if (legal != null) {
          legal.forEach((k, v) {
            if (v is Map) {
              _legalPages[k.toString()] = Map<String, dynamic>.from(v);
            }
          });
        }
        _legalFetched = true;
      } catch (_) {
        // Still mark fetched so a failed API doesn't block navigation.
        _legalFetched = true;
      } finally {
        _legalFetching = false;
        await _dismissBlockingLoader();
      }
    }

    final page = _legalPages[pageKey];
    final title = (page?['title'] as String?)?.trim();
    Get.toNamed(
      AppRoutes.staticPage,
      arguments: {
        'title': (title != null && title.isNotEmpty) ? title : pageTitle,
        'content': page?['content'] as String? ?? '',
      },
    );
  }

  void _showBlockingLoader() {
    Get.dialog(
      const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      barrierDismissible: false,
    );
  }

  Future<void> _dismissBlockingLoader() async {
    if (Get.isDialogOpen ?? false) {
      Get.back();
      // Let the dialog route finish popping before pushing the legal page.
      await Future<void>.delayed(Duration.zero);
    }
  }
}
