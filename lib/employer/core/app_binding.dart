import 'package:get/get.dart';
import '../controllers/language_controller.dart';
import '../controllers/theme_controller.dart';
import '../network/api_client.dart';
import '../services/connectivity_service.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<EmployerThemeController>(EmployerThemeController(), permanent: true);
    Get.put<LanguageController>(LanguageController(), permanent: true);
    Get.put<ConnectivityService>(ConnectivityService(), permanent: true);
    ApiClient.instance.init(); // initialize Dio with current base URL
  }
}
