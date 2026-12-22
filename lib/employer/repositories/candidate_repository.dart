import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/candidate_model.dart';
import '../models/common_response_model.dart';

class CandidateRepository extends BaseRepository {
  Future<PaginatedResponseModel<CandidateModel>> getCandidates({
    required String jobId,
    int page = 1,
    String? status,
    String? search,
    Map<String, dynamic>? filters,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.candidates,
        queryParams: {
          'job_id': jobId,
          'page': page,
          if (status != null) 'status': status,
          if (search != null && search.isNotEmpty) 'search': search,
          ...?filters,
        },
      );
      return PaginatedResponseModel.fromJson(
        res as Map<String, dynamic>,
        CandidateModel.fromJson,
      );
    });
  }

  Future<CommonResponseModel<CandidateModel>> getCandidateDetail(
      String candidateId) {
    return safeApiCall(() async {
      final res =
          await client.get('${ApiConstants.candidateDetail}/$candidateId');
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d != null
            ? CandidateModel.fromJson(d as Map<String, dynamic>)
            : null,
      );
    });
  }

  Future<CommonResponseModel<void>> updateCandidateStatus(
      String candidateId, String status) {
    return safeApiCall(() async {
      String endpoint;
      switch (status) {
        case 'shortlisted':
          endpoint = ApiConstants.shortlistCandidate;
          break;
        case 'rejected':
          endpoint = ApiConstants.rejectCandidate;
          break;
        default:
          endpoint = ApiConstants.reviewCandidate;
      }
      final res = await client.post(endpoint, data: {'candidate_id': candidateId});
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (_) => null,
      );
    });
  }

  Future<CommonResponseModel<void>> saveCandidate(String candidateId) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.saveCandidate,
        data: {'candidate_id': candidateId},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (_) => null,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getResumeDownloadUrl(
      String candidateId) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.downloadResume,
        queryParams: {'candidate_id': candidateId},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  /// GET /employer/jobs/{jobId}/applications/{appId}
  Future<CommonResponseModel<Map<String, dynamic>>> getApplicationDetail({
    required String jobId,
    required String applicationId,
  }) {
    return safeApiCall(() async {
      final path = ApiConstants.applicationDetail(jobId, applicationId);
      final res = await client.get(path);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  /// POST /employer/jobs/{jobId}/applications/{appId}/status
  /// action: 'shortlist' | 'reject'
  /// reason: optional (used for reject)
  Future<CommonResponseModel<Map<String, dynamic>>> updateApplicationStatus({
    required String jobId,
    required String applicationId,
    required String action,
    String? reason,
  }) {
    return safeApiCall(() async {
      final body = <String, dynamic>{'action': action};
      if (reason != null && reason.isNotEmpty) body['reason'] = reason;
      final res = await client.post(
        ApiConstants.applicationStatus(jobId, applicationId),
        data: body,
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  /// GET /employer/saved-candidates/{userId}
  Future<CommonResponseModel<Map<String, dynamic>>> getSavedCandidateDetail(
      String userId) {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.savedCandidate(userId));
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) {
          if (d is Map<String, dynamic>) return d;
          if (d is Map) return Map<String, dynamic>.from(d);
          return null;
        },
      );
    });
  }

  /// POST /employer/saved-candidates/{userId}
  Future<CommonResponseModel<Map<String, dynamic>>> saveApplicationCandidate(
      String userId) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.savedCandidate(userId),
      );
      return _bookmarkResponse(res);
    });
  }

  /// DELETE /employer/saved-candidates/{userId}
  Future<CommonResponseModel<Map<String, dynamic>>> unsaveApplicationCandidate(
      String userId) {
    return safeApiCall(() async {
      final res = await client.delete(
        ApiConstants.savedCandidate(userId),
      );
      return _bookmarkResponse(res);
    });
  }

  CommonResponseModel<Map<String, dynamic>> _bookmarkResponse(dynamic response) {
    if (response == null || response == '') {
      return const CommonResponseModel(success: true, message: '');
    }
    return CommonResponseModel.fromJson(
      response as Map<String, dynamic>,
      (data) => data is Map<String, dynamic> ? data : null,
    );
  }

  /// POST /employer/jobs/{jobId}/applications/{appId}/message
  Future<CommonResponseModel<Map<String, dynamic>>> sendApplicationMessage({
    required String jobId,
    required String applicationId,
    required String message,
  }) {
    return safeApiCall(() async {
      final path = ApiConstants.applicationMessage(jobId, applicationId);
      final body = {'message': message};
      final res = await client.post(path, data: body);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }
}

