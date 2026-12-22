import 'package:get/get.dart';
import '../data/job_category_model.dart';

class CategorySubsController extends GetxController {
  final RxString categoryName = ''.obs;
  final RxnInt categoryId = RxnInt();
  final RxList<SubcategoryModel> subcategories = <SubcategoryModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      categoryName.value = (args['categoryName'] as String?) ?? '';
      final rawId = args['categoryId'];
      if (rawId is int) {
        categoryId.value = rawId;
      } else if (rawId != null) {
        categoryId.value = int.tryParse(rawId.toString());
      }
      final subs = args['subcategories'];
      if (subs is List<SubcategoryModel>) {
        subcategories.value = subs;
      } else if (subs is List) {
        subcategories.value = subs.whereType<SubcategoryModel>().toList();
      }
    }
  }
}
