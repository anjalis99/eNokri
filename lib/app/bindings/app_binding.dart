import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../controllers/internet_controller.dart';
import '../controllers/theme_controller.dart';
import '../../employer/controllers/language_controller.dart' as emp_lang;
import '../../employer/controllers/theme_controller.dart';
import '../../employer/network/api_client.dart';
import '../../employer/services/connectivity_service.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    // Single permanent instance — avoids duplicate connectivity listeners.
    if (!Get.isRegistered<InternetController>()) {
      Get.put<InternetController>(InternetController(), permanent: true);
    }

    // Initialize Theme Controller
    Get.lazyPut<ThemeController>(
      () => ThemeController(),
      fenix: true,
    );

    // Initialize App Controller
    Get.lazyPut<AppController>(
      () => AppController(),
      fenix: true,
    );

    if (!Get.isRegistered<EmployerThemeController>()) {
      Get.put<EmployerThemeController>(
        EmployerThemeController(),
        permanent: true,
      );
    }
    if (!Get.isRegistered<emp_lang.LanguageController>()) {
      Get.put<emp_lang.LanguageController>(
        emp_lang.LanguageController(),
        permanent: true,
      );
    }
    if (!Get.isRegistered<ConnectivityService>()) {
      Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
    }
    ApiClient.instance.init();
  }
}
