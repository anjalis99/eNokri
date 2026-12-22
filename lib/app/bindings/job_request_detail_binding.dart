import 'package:get/get.dart';

import '../controllers/job_request_detail_controller.dart';

class JobRequestDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<JobRequestDetailController>(() => JobRequestDetailController());
  }
}
