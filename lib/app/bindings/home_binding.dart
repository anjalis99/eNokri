import 'package:get/get.dart';
import '../controllers/account_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/my_job_requests_controller.dart';
import '../controllers/my_jobs_controller.dart';
import '../controllers/notification_controller.dart';
import '../controllers/premium_controller.dart';
import '../controllers/search_jobs_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // fenix: keep home categories in memory if the home route is briefly
    // disposed, so the grid does not reload every time the user returns.
    Get.lazyPut<HomeController>(() => HomeController(), fenix: true);
    Get.lazyPut<NotificationController>(
      () => NotificationController(),
      fenix: true,
    );
    // fenix: job cards on pushed routes may create this first; GetX then
    // disposes it with that route, and the My Jobs tab must still find it.
    Get.lazyPut<MyJobsController>(() => MyJobsController(), fenix: true);
    Get.lazyPut<MyJobRequestsController>(
      () => MyJobRequestsController(),
      fenix: true,
    );
    Get.lazyPut<SearchJobsController>(() => SearchJobsController(), fenix: true);
    Get.lazyPut<AccountController>(() => AccountController(), fenix: true);
    Get.lazyPut<PremiumController>(() => PremiumController(), fenix: true);
  }
}
