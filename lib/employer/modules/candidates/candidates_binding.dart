import 'package:get/get.dart';
import 'candidates_controller.dart';

class CandidatesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CandidatesController>(
      () => CandidatesController(),
      fenix: true,
    );
  }
}
