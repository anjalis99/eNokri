import 'package:get/get.dart';
import '../controllers/search_jobs_controller.dart';

class SearchJobsBinding extends Bindings {
  @override
  void dependencies() {
    // fenix: recreate after dispose without breaking Home tab SearchView
    if (!Get.isRegistered<SearchJobsController>()) {
      Get.lazyPut<SearchJobsController>(
        () => SearchJobsController(),
        fenix: true,
      );
    }
  }
}
