import 'package:get/get.dart';
import 'job_requests_controller.dart';

class JobRequestsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<JobRequestsController>(
      () => JobRequestsController(),
      fenix: true,
    );
  }
}
