
import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/common_response_model.dart';
import '../models/user_requirement_model.dart';
import '../utils/candidate_availability.dart';

class UserRequirementRepository extends BaseRepository {
  Future<PaginatedResponseModel<UserRequirementModel>> getUserRequirements({
    int? cityId,
    int? categoryId,
    String? search,
    int page = 1,
    int perPage = 15,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.userRequirements,
        queryParams: {
          'page': page,
          'per_page': perPage,
          if (cityId != null) 'city_id': cityId,
          if (categoryId != null) 'category_id': categoryId,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      return _parseListResponse(res as Map<String, dynamic>);
    });
  }

  PaginatedResponseModel<UserRequirementModel> _parseListResponse(
    Map<String, dynamic> json,
  ) {
    final success = json['success'] as bool? ?? false;
    final message = json['message'] as String? ?? '';
    final data = json['data'];
    final meta = json['meta'] as Map<String, dynamic>? ?? {};

    List<dynamic> items = const [];
    Map<String, dynamic> pagination = {};

    if (data is List<dynamic>) {
      items = data;
    } else if (data is Map<String, dynamic>) {
      items = (data['items'] as List<dynamic>?) ??
          (data['requirements'] as List<dynamic>?) ??
          (data['user_requirements'] as List<dynamic>?) ??
          (data['data'] as List<dynamic>?) ??
          const [];
      pagination = data['pagination'] as Map<String, dynamic>? ?? {};
    }

    final currentPage = pagination['current_page'] as int? ??
        meta['current_page'] as int? ??
        1;
    final totalPages = pagination['last_page'] as int? ??
        pagination['total_pages'] as int? ??
        meta['total_pages'] as int? ??
        1;
    final totalCount = pagination['total'] as int? ??
        meta['total_count'] as int? ??
        items.length;
    final hasMore =
        pagination['has_more'] as bool? ?? (currentPage < totalPages);

    return PaginatedResponseModel<UserRequirementModel>(
      success: success,
      message: message,
      data: items
          .whereType<Map>()
          .map((e) => UserRequirementModel.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList(),
      currentPage: currentPage,
      totalPages: hasMore == false && items.isNotEmpty && totalPages <= 1
          ? currentPage
          : totalPages,
      totalCount: totalCount,
      extra: {'has_more': hasMore},
    );
  }

  Future<CommonResponseModel<UserRequirementModel>> getUserRequirementDetail(
    String requirementId,
  ) {
    return safeApiCall(() async {
      final res = await client.get(
        '${ApiConstants.userRequirements}/$requirementId',
      );
      final json = res as Map<String, dynamic>;
      return CommonResponseModel.fromJson(
        json,
        (d) {
          if (d == null) return null;
          if (d is! Map<String, dynamic>) return null;
          return UserRequirementModel.fromDetailJson(d);
        },
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> updateStatus({
    required String requirementId,
    required String action,
    String? reason,
  }) {
    return safeApiCall(() async {
      final data = <String, dynamic>{'action': action};
      if (reason != null && reason.trim().isNotEmpty) {
        data['reason'] = reason.trim();
      }
      final path = ApiConstants.userRequirementStatus(requirementId);
      final res = await client.post(path, data: data);
      final json = Map<String, dynamic>.from(res as Map);
      // Prefer nested requirement payload when present.
      dynamic payload = json['data'];
      if (payload is Map) {
        final map = Map<String, dynamic>.from(payload);
        final nested = map['user_job_requirement'] ??
            map['user_requirement'] ??
            map['requirement'];
        if (nested is Map) {
          final block = Map<String, dynamic>.from(nested);
          for (final key in CandidateAvailability.availabilityKeys) {
            if (map.containsKey(key)) block.putIfAbsent(key, () => map[key]);
          }
          if (map['user'] is Map) block.putIfAbsent('user', () => map['user']);
          payload = block;
        } else {
          payload = map;
        }
      }
      return CommonResponseModel(
        success: json['success'] as bool? ?? false,
        message: (json['message'] ?? '').toString(),
        data: payload is Map ? Map<String, dynamic>.from(payload) : null,
      );
    });
  }
}
