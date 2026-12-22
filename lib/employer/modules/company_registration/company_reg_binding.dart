import 'package:get/get.dart';
import 'company_reg_controller.dart';

class CompanyRegBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CompanyRegController>(() => CompanyRegController());
  }
}
