import 'package:get/get.dart';
import '../../core/session/session_manager.dart';
import '../../shared/auth/otp_restore.dart';
import '../../shared/auth/pending_otp_session.dart';
import '../routes/app_pages.dart';

class SplashController extends GetxController {
  var _navigated = false;

  @override
  void onReady() {
    super.onReady();
    _navigate();
  }

  Future<void> _navigate() async {
    // Pending OTP → skip splash delay so SMS return feels continuous.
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
      // No transition — avoid splash → OTP flash after SMS return.
      if (OtpRestore.goIfPending(force: true)) return;
      Get.offAllNamed(SessionManager.splashDestination());
    } catch (_) {
      Get.offAllNamed(Routes.welcome);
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
