import 'package:get/get.dart';

import '../controllers/my_job_requests_controller.dart';

class MyJobRequestsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MyJobRequestsController>(
      () => MyJobRequestsController(),
      fenix: true,
    );
  }
}
