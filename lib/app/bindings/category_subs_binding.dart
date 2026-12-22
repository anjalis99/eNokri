import 'package:get/get.dart';
import '../controllers/category_subs_controller.dart';

class CategorySubsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategorySubsController>(
      () => CategorySubsController(),
      fenix: true,
    );
  }
}
