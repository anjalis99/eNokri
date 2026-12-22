import '../services/job_categories_loader.dart';
import 'api_config.dart';
import 'api_service.dart';
import 'job_category_model.dart';
import 'job_request_model.dart';

class JobRequestRepository {
  final ApiService _apiService;

  JobRequestRepository({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  Future<List<JobCategory>> fetchCategories() async {
    final response = await _apiService.get(ApiConfig.employerCategoriesEndpoint);
    return JobCategoriesLoader.parse(response);
  }

  Future<List<JobRequestModel>> fetchMyRequests() async {
    final response = await _apiService.getWithAuth(
      ApiConfig.userJobRequirementsEndpoint,
    );
    if (response == null || response['success'] != true) {
      final message =
          response?['message']?.toString() ?? 'something_went_wrong';
      throw message;
    }

    final data = response['data'];
    final items = _extractItems(data);
    return items
        .whereType<Map>()
        .map((e) => JobRequestModel.fromJson(Map<String, dynamic>.from(e)))
        .where((r) => r.id > 0)
        .toList();
  }

  Future<JobRequestModel?> fetchDetail(int id) async {
    final response = await _apiService.getWithAuth(
      ApiConfig.userJobRequirementDetailEndpoint(id),
    );
    if (response == null || response['success'] != true) {
      final message =
          response?['message']?.toString() ?? 'something_went_wrong';
      throw message;
    }

    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final item = data['requirement'] ??
          data['user_job_requirement'] ??
          data['user_requirement'];
      final nested = item is Map ? Map<String, dynamic>.from(item) : null;
      final wrapperId = data['id'];
      final wrapper = wrapperId == null || wrapperId.toString() == id.toString()
          ? data
          : const <String, dynamic>{};
      final detail = <String, dynamic>{
        ...wrapper,
        ...?nested,
        'id': nested?['id'] ?? wrapperId ?? id,
      };
      // A detail wrapper may carry data that the nested requirement omits.
      for (final key in [
        'employer_details',
        'shortlisted_employer',
        'hired_employer_details',
        'hired_employer',
        'hired_by',
        'shortlisted_by',
        'employer',
        'company',
        'employer_action',
      ]) {
        detail[key] ??= wrapper[key];
      }
      for (final key in const [
        'employer_rejection_reason',
        'rejection_reason',
        'reject_reason',
        'reason',
      ]) {
        final reason = detail[key];
        if (reason is! String ||
            reason.trim().isEmpty ||
            reason.trim().toLowerCase() == 'null') {
          detail[key] = wrapper[key];
        }
      }
      final request = JobRequestModel.fromJson(detail);
      return request.id == id ? request : null;
    }
    return null;
  }

  Future<Map<String, dynamic>> submitRequirement(
    Map<String, String> fields, {
    String? filePath,
    String fileFieldName = 'resume',
  }) async {
    final response = await _apiService.postMultipartWithFileAndAuth(
      ApiConfig.userJobRequirementsEndpoint,
      fields: fields,
      filePath: filePath,
      fileFieldName: fileFieldName,
    );
    if (response == null) {
      return {'success': false, 'message': 'No response from server'};
    }
    return Map<String, dynamic>.from(response as Map);
  }

  Future<String?> cancelRequirement(int id) async {
    final response = await _apiService.postWithAuth(
      ApiConfig.userJobRequirementCancelEndpoint(id),
      body: {},
    );
    if (response != null && response['success'] == true) {
      return null;
    }
    return response?['message']?.toString() ?? 'something_went_wrong';
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      final items = data['items'];
      if (items is List) return items;
      final requirements = data['requirements'];
      if (requirements is List) return requirements;
    }
    return const [];
  }
}
