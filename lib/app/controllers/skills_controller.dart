import 'package:get/get.dart';
import '../data/api_config.dart';
import '../data/api_service.dart';
import '../routes/app_pages.dart';
import '../services/profile_completion_flow.dart';
import '../utils/app_utils.dart';

class SkillModel {
  final int id;
  final String name;
  final String slug;

  SkillModel({required this.id, required this.name, required this.slug});

  factory SkillModel.fromJson(Map<String, dynamic> json) => SkillModel(
        id: json['id'] as int,
        name: json['name'] as String,
        slug: json['slug'] as String,
      );
}

class SkillsController extends GetxController {
  final ApiService _apiService = ApiService();

  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxList<SkillModel> allSkills = <SkillModel>[].obs;
  final RxSet<int> selectedSkillIds = <int>{}.obs;
  final RxString selectionError = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _loadData();
  }

  Future<void> _loadData() async {
    isLoading.value = true;
    try {
      await Future.wait([_fetchAllSkills(), _fetchProfileSkills()]);
    } finally {
      isLoading.value = false;
      if (ProfileCompletionFlow.isActive && selectedSkillIds.isEmpty) {
        selectionError.value = 'skills_required'.tr;
      }
    }
  }

  Future<void> _fetchAllSkills() async {
    try {
      final response =
          await _apiService.getAuth(ApiConfig.skillsListEndpoint);
      if (response != null && response['success'] == true) {
        final list = response['data']['skills'] as List;
        allSkills.value =
            list.map((s) => SkillModel.fromJson(s as Map<String, dynamic>)).toList();
      }
    } catch (e) {
      AppUtils.showError('skills_update_failed'.tr);
    }
  }

  Future<void> _fetchProfileSkills() async {
    try {
      final response =
          await _apiService.getAuth(ApiConfig.profileSkillsEndpoint);
      if (response != null && response['success'] == true) {
        final ids = response['data']['skill_ids'] as List;
        selectedSkillIds.value = ids.map((e) => e as int).toSet();
      }
    } catch (_) {
      // pre-selection fails silently — user can still select fresh
    }
  }

  void toggleSkill(int id) {
    if (selectedSkillIds.contains(id)) {
      selectedSkillIds.remove(id);
    } else {
      selectedSkillIds.add(id);
    }
    if (selectedSkillIds.isNotEmpty) {
      selectionError.value = '';
    }
  }

  Future<void> saveChanges() async {
    if (selectedSkillIds.isEmpty) {
      selectionError.value = 'skills_required'.tr;
      return;
    }
    selectionError.value = '';
    isSaving.value = true;
    try {
      final response = await _apiService.postWithAuth(
        ApiConfig.profileSkillsUpdateEndpoint,
        body: {'skill_ids': selectedSkillIds.toList()},
      );
      if (response != null && response['success'] == true) {
        isSaving.value = false;
        final continued =
            await ProfileCompletionFlow.completeCurrentSection(Routes.skills);
        if (!continued) {
          AppUtils.safeBack();
        }
        AppUtils.showSuccess(
            (response['message'] ?? 'skills_updated'.tr).toString());
        return;
      } else if (response != null) {
        AppUtils.showError(
            (response['message'] ?? 'skills_update_failed'.tr).toString());
      }
    } catch (e) {
      AppUtils.showError(e.toString());
    } finally {
      isSaving.value = false;
    }
  }
}

