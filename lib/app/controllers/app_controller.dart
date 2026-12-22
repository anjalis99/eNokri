import 'package:get/get.dart';
import 'internet_controller.dart';
import 'theme_controller.dart';
import 'localization_controller.dart';

class AppController extends GetxController {
  late final InternetController internetController;
  late final ThemeController themeController;
  late final LocalizationController localizationController;

  @override
  void onInit() {
    super.onInit();
    internetController = Get.find<InternetController>();
    themeController = Get.find<ThemeController>();
    localizationController = Get.find<LocalizationController>();
  }

  @override
  void onClose() {
    super.onClose();
  }
}
