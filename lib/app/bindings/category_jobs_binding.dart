import 'package:get/get.dart';
import '../controllers/category_jobs_controller.dart';
import '../data/user_storage.dart';

class CategoryJobsBinding extends Bindings {
  @override
  void dependencies() {
    final cityId = UserStorage().cityId;
    final defaultCityId = cityId > 0 ? cityId : null;
    // Reuse the live controller when GetX re-runs this binding for the
    // same open. Recreating it reloads the category list and jumps scroll.
    if (Get.isRegistered<CategoryJobsController>()) {
      final existing = Get.find<CategoryJobsController>();
      if (existing.matchesArgs(Get.arguments, defaultCityId: defaultCityId)) {
        return;
      }
      Get.delete<CategoryJobsController>(force: true);
    }
    Get.put(CategoryJobsController(defaultCityId: defaultCityId));
  }
}
