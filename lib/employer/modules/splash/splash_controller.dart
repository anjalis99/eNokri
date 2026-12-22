import 'package:get/get.dart';
import '../../../shared/auth/otp_restore.dart';
import '../../../shared/auth/pending_otp_session.dart';
import '../../core/base_controller.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';

class EmployerSplashController extends BaseController {
  var _navigated = false;

  @override
  void onInit() {
    super.onInit();
    _navigate();
  }

  Future<void> _navigate() async {
    if (PendingOtpSession.hasPending) {
      _goNext();
      return;
    }
    // Session is already on disk. A short brand frame is enough before home.
    await Future.delayed(const Duration(milliseconds: 450));
    _goNext();
  }

  void _goNext() {
    if (_navigated) return;
    _navigated = true;
    try {
      if (OtpRestore.goIfPending(force: true)) return;
      if (!AppPreferences.isOnboarded()) {
        Get.offAllNamed(AppRoutes.language);
      } else if (!AppPreferences.isLoggedIn()) {
        Get.offAllNamed(AppRoutes.login);
      } else if (!AppPreferences.isProfileComplete()) {
        Get.offAllNamed(AppRoutes.profileSetup);
      } else {
        Get.offAllNamed(AppRoutes.main);
      }
    } catch (_) {
      Get.offAllNamed(AppRoutes.login);
    }
  }

  @override
  void onClose() {
    if (!_navigated) {
      Future.microtask(_goNext);
    }
    super.onClose();
  }
}
