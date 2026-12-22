import 'package:get/get.dart';

class LanguageBinding extends Bindings {
  @override
  void dependencies() {
    // LanguageController is already in AppBinding as permanent
    // No additional lazy puts needed
  }
}
