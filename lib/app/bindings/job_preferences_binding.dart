import 'package:get/get.dart';
import '../controllers/job_preferences_controller.dart';

class JobPreferencesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<JobPreferencesController>(
        () => JobPreferencesController(),
        fenix: true);
  }
}
