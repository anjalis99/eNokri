import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/api_config.dart';
import '../data/api_service.dart';
import '../routes/app_pages.dart';
import '../utils/mobile_input_utils.dart';
import '../utils/app_utils.dart';
import '../../shared/auth/pending_otp_session.dart';
import '../../shared/auth/registration_conflict.dart';

class AuthController extends GetxController {
  AuthController({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  static const loginTag = 'auth_login';
  static const registerTag = 'auth_register';

  final phone = ''.obs;
  final mobileCtrl = TextEditingController();
  final RxBool isLoading = false.obs;

  final ApiService _apiService;
  final ApiConfig _apiConfig = ApiConfig();

  @override
  void onInit() {
    super.onInit();
    phone.value = '';
    _apiConfig.init(baseUrl: 'https://ohoenokri.com/api/v1');
  }

  @override
  void onClose() {
    mobileCtrl.dispose();
    super.onClose();
  }

  Future<void> sendLoginOtp() => _sendOtp(isRegister: false);

  Future<void> sendRegistrationOtp() => _sendOtp(isRegister: true);

  Future<void> _sendOtp({required bool isRegister}) async {
    if (isLoading.value || isClosed) return;
    final phoneNum = MobileInputUtils.finalizeIndianMobile(
      mobileCtrl.text.trim(),
    );
    if (phoneNum.isNotEmpty) {
      mobileCtrl.text = phoneNum;
      phone.value = phoneNum;
    }

    if (phoneNum.isEmpty || !MobileInputUtils.isValidIndianMobile(phoneNum)) {
      AppUtils.showWarning('invalid_mobile'.tr);
      return;
    }

    if (isRegister) {
      await _callRegisterSendOtpApi(phoneNum);
    } else {
      await _callLoginSendOtpApi(phoneNum);
    }
  }

  // Register: POST /auth/mobile/send-otp (multipart)
  Future<void> _callRegisterSendOtpApi(String phoneNum) async {
    isLoading.value = true;
    try {
      final result = await _apiService.postMultipartStatus(
        ApiConfig.sendOtpEndpoint,
        fields: {'mobile': phoneNum},
      );
      if (isClosed) return;
      final response = result.body;
      if (registrationRequiresLogin(
        statusCode: result.statusCode,
        data: response['data'],
        message: result.message,
      )) {
        mobileCtrl.clear();
        phone.value = '';
        PendingOtpSession.clearRegistration(isEmployer: false);
        FocusManager.instance.primaryFocus?.unfocus();
        if (await showRegistrationConflict() && !isClosed) {
          Get.offAllNamed(Routes.login);
        }
        return;
      }

      if (result.isSuccess && response['success'] == true) {
        final otpData = Map<String, dynamic>.from(
          (response['data'] as Map?) ?? const {},
        );
        PendingOtpSession.saveUser(
          phone: phoneNum,
          isRegister: true,
          otpData: otpData,
          restartResendCooldown: true,
        );
        PendingOtpSession.flush();
        AppUtils.showSuccess(
          (response['message'] ?? 'otp_resent_success'.tr).toString(),
        );
        Get.toNamed(
          Routes.otp,
          arguments: {
            'phone': phoneNum,
            'isRegister': true,
            'otpData': otpData,
          },
        );
      } else {
        AppUtils.showError(
          result.message.isEmpty ? 'failed_send_otp'.tr : result.message,
        );
      }
    } catch (e) {
      if (isClosed) return;
      final msg = e.toString();
      AppUtils.showError(
        msg.isEmpty || msg == 'null' ? 'connection_failed'.tr : msg,
      );
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }

  // Login: POST /auth/login/send-otp (JSON body)
  Future<void> _callLoginSendOtpApi(String phoneNum) async {
    isLoading.value = true;
    try {
      final result = await _apiService.postStatus(
        ApiConfig.loginSendOtpEndpoint,
        body: {'mobile': phoneNum},
      );

      if (isClosed) return;
      final response = result.body;
      final loginAccepted = result.isSuccess && response['success'] == true;
      final hasRegistrationMessage = isRegistrationPrompt(result.message);
      if (kDebugMode) {
        debugPrint(
          '[SeekerLoginOtp] POST ${ApiConfig.loginSendOtpEndpoint} '
          'status=${result.statusCode} accepted=$loginAccepted '
          'registrationMessage=$hasRegistrationMessage',
        );
      }
      if (!loginAccepted && hasRegistrationMessage) {
        AppUtils.showError(Get.locale?.languageCode == 'hi'
            ? 'लॉगिन OTP नहीं भेजा जा सका। कृपया थोड़ी देर बाद फिर कोशिश करें।'
            : 'Could not send login OTP. Please try again later.');
        return;
      }
      if (loginAccepted) {
        final otpData = Map<String, dynamic>.from(
          (response['data'] as Map?) ?? const {},
        );
        PendingOtpSession.saveUser(
          phone: phoneNum,
          isRegister: false,
          otpData: otpData,
          restartResendCooldown: true,
        );
        PendingOtpSession.flush();
        AppUtils.showSuccess(
          hasRegistrationMessage || result.message.isEmpty
              ? 'otp_resent_success'.tr
              : result.message,
        );
        Get.toNamed(
          Routes.otp,
          arguments: {
            'phone': phoneNum,
            'isRegister': false,
            'otpData': otpData,
          },
        );
      } else {
        AppUtils.showError(result.message.isEmpty ? 'failed_send_otp'.tr : result.message);
      }
    } catch (e) {
      if (isClosed) return;
      final msg = e.toString();
      AppUtils.showError(
        msg.isEmpty || msg == 'null' ? 'connection_failed'.tr : msg,
      );
    } finally {
      if (!isClosed) isLoading.value = false;
    }
  }
}
