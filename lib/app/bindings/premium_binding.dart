import 'package:get/get.dart';

import '../controllers/premium_controller.dart';

class PremiumBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<PremiumController>()) {
      Get.lazyPut<PremiumController>(() => PremiumController(), fenix: true);
    }
  }
}
