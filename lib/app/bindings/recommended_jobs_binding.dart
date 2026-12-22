import 'package:get/get.dart';
import '../controllers/recommended_jobs_controller.dart';

class RecommendedJobsBinding extends Bindings {
  @override
  void dependencies() {
    // Fresh controller per open so the category id matches the arguments.
    if (Get.isRegistered<RecommendedJobsController>()) {
      Get.delete<RecommendedJobsController>(force: true);
    }
    Get.put(RecommendedJobsController());
  }
}
