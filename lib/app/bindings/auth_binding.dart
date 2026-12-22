import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

/// Login and register each get their own tagged [AuthController], because
/// `Get.offNamed` between them deletes the previous route's controller
/// (and disposes its TextEditingController) while the new page is visible.
class AuthBinding extends Bindings {
  final String tag;

  AuthBinding({required this.tag});

  @override
  void dependencies() {
    Get.lazyPut<AuthController>(() => AuthController(), tag: tag, fenix: true);
  }
}
