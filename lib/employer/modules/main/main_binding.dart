import 'package:get/get.dart';
import '../dashboard/dashboard_binding.dart';
import '../jobs/jobs_binding.dart';
import '../candidates/candidates_binding.dart';
import '../notifications/notifications_binding.dart';
import '../profile/profile_binding.dart';
import '../settings/settings_binding.dart';
import 'main_controller.dart';

class MainBinding extends Bindings {
  @override
  void dependencies() {
    // fenix on shared controllers: a pushed route may create one first; GetX
    // then disposes it with that route and the main tabs must still find it.
    Get.lazyPut<MainController>(() => MainController(), fenix: true);
    DashboardBinding().dependencies();
    JobsBinding().dependencies();
    CandidatesBinding().dependencies();
    NotificationsBinding().dependencies();
    ProfileBinding().dependencies();
    SettingsBinding().dependencies();
  }
}
