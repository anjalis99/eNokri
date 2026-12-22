import 'package:get/get.dart';

import '../controllers/job_request_form_controller.dart';

class JobRequestFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<JobRequestFormController>(() => JobRequestFormController());
  }
}
