import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../app/controllers/otp_controller.dart';
import '../../employer/modules/auth/auth_controller.dart';
import 'otp_restore.dart';
import 'pending_otp_session.dart';

/// Flushes pending OTP to disk whenever the app backgrounds (SMS / Recents),
/// and on resume jumps straight back to OTP (no splash/login flash).
class OtpLifecycleGuard extends GetxService with WidgetsBindingObserver {
  static OtpLifecycleGuard get to => Get.find<OtpLifecycleGuard>();

  Future<OtpLifecycleGuard> init() async {
    WidgetsBinding.instance.addObserver(this);
    return this;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!OtpRestore.isOnOtpRoute && !PendingOtpSession.hasPending) return;

    // Leaving app (SMS / other phone / WhatsApp) — force durable save.
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      PendingOtpSession.touch();
      PendingOtpSession.flush();
      return;
    }

    // Coming back — land on OTP + sync wall-clock resend timer.
    if (state == AppLifecycleState.resumed && PendingOtpSession.hasPending) {
      PendingOtpSession.touch();
      PendingOtpSession.flush();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        OtpRestore.goIfPending();
        _syncResendTimers();
      });
    }
  }

  void _syncResendTimers() {
    if (Get.isRegistered<OtpController>()) {
      Get.find<OtpController>().syncResendTimerFromSession();
    }
    try {
      EmployerAuthController.findByTag(EmployerAuthController.pendingOtpTag)
          .syncResendTimerFromSession();
    } catch (_) {}
    final args = Get.arguments;
    if (args is Map && args['authTag'] is String) {
      try {
        EmployerAuthController.findByTag(args['authTag'] as String)
            .syncResendTimerFromSession();
      } catch (_) {}
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
