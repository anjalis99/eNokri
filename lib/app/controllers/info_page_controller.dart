import 'package:get/get.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';

class InfoPageController extends GetxController {
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool dataLoaded = false.obs;

  Map<String, dynamic> privacyPolicy = {};
  Map<String, dynamic> termsConditions = {};
  Map<String, dynamic> aboutUs = {};
  List<Map<String, dynamic>> faqs = [];

  final ApiService _apiService = ApiService();

  @override
  void onInit() {
    super.onInit();
    fetchSettings();
  }

  Future<void> fetchSettings() async {
    if (dataLoaded.value) return;
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final response =
          await _apiService.get(ApiConfig.businessSettingsEndpoint);
      isLoading.value = false;

      if (response != null && response is Map && response['success'] == true) {
        final data = response['data'] as Map? ?? {};
        final legal = data['legal'] as Map? ?? {};

        privacyPolicy =
            Map<String, dynamic>.from(legal['privacy_policy'] ?? {});
        termsConditions =
            Map<String, dynamic>.from(legal['terms_and_conditions'] ?? {});
        aboutUs = Map<String, dynamic>.from(legal['about_us'] ?? {});

        final faqList = data['faqs'] as List? ?? [];
        faqs = faqList.map((e) => Map<String, dynamic>.from(e)).toList();

        dataLoaded.value = true;
      } else {
        errorMessage.value =
            (response?['message'] ?? 'content_load_failed'.tr).toString();
      }
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'content_load_failed'.tr;
    }
  }

  Map<String, dynamic> getLegalContent(String type) {
    switch (type) {
      case 'privacy_policy':
        return privacyPolicy;
      case 'terms_and_conditions':
        return termsConditions;
      case 'about_us':
        return aboutUs;
      default:
        return {};
    }
  }
}
