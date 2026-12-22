import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../app/views/auth/otp_view.dart';
import '../../employer/modules/auth/auth_controller.dart';
import '../../employer/modules/auth/screens/otp_screen.dart';
import '../../employer/routes/app_routes.dart';
import 'pending_otp_session.dart';

/// Brings the user straight back to the OTP screen after SMS / background.
/// Uses [Transition.noTransition] so login/splash never flash first.
class OtpRestore {
  OtpRestore._();

  static bool get isOnOtpRoute {
    final route = Get.currentRoute;
    return route == Routes.otp || route == AppRoutes.otpVerification;
  }

  /// Returns true if navigation was performed.
  static bool goIfPending({bool force = false}) {
    final pending = PendingOtpSession.read();
    if (pending == null) return false;
    if (!force && isOnOtpRoute) return false;

    PendingOtpSession.touch();
    PendingOtpSession.flush();

    if (pending.isEmployer) {
      final controller = EmployerAuthController.ensureForPendingOtp(
        mobile: pending.phone,
        isLogin: pending.isLogin,
      );
      Get.offAll(
        () => const OtpScreen(),
        routeName: AppRoutes.otpVerification,
        arguments: pending.toEmployerArgs(controller.tag),
        transition: Transition.noTransition,
        duration: Duration.zero,
      );
      return true;
    }

    Get.offAll(
      () => const OtpView(),
      routeName: Routes.otp,
      arguments: pending.toUserArgs(),
      transition: Transition.noTransition,
      duration: Duration.zero,
    );
    return true;
  }
}
