import 'package:get/get.dart';
import '../hired/hired_controller.dart';
import '../job_requests/job_requests_controller.dart';
import 'create_job_controller.dart';
import 'job_detail_controller.dart';
import 'jobs_controller.dart';

class JobsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<JobsController>(() => JobsController(), fenix: true);
    Get.lazyPut<JobRequestsController>(
      () => JobRequestsController(),
      fenix: true,
    );
    Get.lazyPut<HiredController>(() => HiredController(), fenix: true);
    Get.lazyPut<JobDetailsController>(() => JobDetailsController(), fenix: true);
    // Always delete and re-register so onInit fires with the current
    // route arguments (create-new vs edit-existing job).
    Get.delete<CreateJobController>(force: true);
    Get.lazyPut<CreateJobController>(() => CreateJobController());
  }
}
