import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/common_response_model.dart';
import '../models/hired_employer_model.dart';
import '../storage/app_preferences.dart';

/// Hired Staff list:
/// `GET /employer/user-requirements?page=&per_page=&status=hired`
class HiredEmployerRepository extends BaseRepository {
  Future<PaginatedResponseModel<HiredEmployerModel>> getHiredEmployers({
    int page = 1,
    int perPage = 50,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.hiredEmployers,
        queryParams: {
          'page': page,
          'per_page': perPage,
          'status': 'hired',
        },
      );
      final parsed = _parseListResponse(res as Map<String, dynamic>);

      // Trust this endpoint — show whatever API returns for status=hired.
      // (Backend may still send status:"active"; UI shows Hired chip.)
      final fromApi = parsed.data.map(_asHiredDisplay).toList();

      final merged = <String, HiredEmployerModel>{
        for (final item in fromApi)
          if (item.id.isNotEmpty) item.id: item,
      };

      // Keep locally hired rows if API omits them.
      if (page <= 1) {
        for (final entry in AppPreferences.getHiredStaffCache().entries) {
          final id = entry.key.toString();
          if (id.isEmpty || merged.containsKey(id)) continue;
          final raw = entry.value;
          if (raw is! Map) continue;
          merged[id] = _asHiredDisplay(
            HiredEmployerModel.fromJson(Map<String, dynamic>.from(raw)),
          );
        }
      }

      final items = merged.values.toList();
      debugPrint(
        '[HIRE_DEBUG] hired staff API items=${parsed.data.length} '
        'final=${items.length} ids=${items.map((e) => e.id).toList()}',
      );

      final totalCount = parsed.totalCount > items.length
          ? parsed.totalCount
          : items.length;

      return PaginatedResponseModel<HiredEmployerModel>(
        success: parsed.success,
        message: parsed.message,
        data: items,
        currentPage: parsed.currentPage,
        totalPages: parsed.totalPages,
        totalCount: totalCount,
        extra: parsed.extra,
      );
    });
  }

  Future<CommonResponseModel<HiredEmployerModel>> getHiredEmployerDetail(
    String id,
  ) {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.hiredEmployerDetail(id));
      final json = res as Map<String, dynamic>;
      return CommonResponseModel.fromJson(
        json,
        (d) {
          if (d == null) return null;
          if (d is! Map) return null;
          return _asHiredDisplay(
            HiredEmployerModel.fromDetailJson(
              Map<String, dynamic>.from(d),
            ),
          );
        },
      );
    });
  }

  PaginatedResponseModel<HiredEmployerModel> _parseListResponse(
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
          (data['hired_employers'] as List<dynamic>?) ??
          (data['requirements'] as List<dynamic>?) ??
          (data['user_requirements'] as List<dynamic>?) ??
          (data['data'] as List<dynamic>?) ??
          const [];
      pagination = data['pagination'] as Map<String, dynamic>? ?? {};
    }

    final parsed = items
        .whereType<Map>()
        .map((e) => HiredEmployerModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final currentPage = pagination['current_page'] as int? ??
        meta['current_page'] as int? ??
        1;
    final totalPages = pagination['last_page'] as int? ??
        pagination['total_pages'] as int? ??
        meta['total_pages'] as int? ??
        1;
    final totalCount = pagination['total'] as int? ??
        meta['total_count'] as int? ??
        parsed.length;
    final hasMore =
        pagination['has_more'] as bool? ?? (currentPage < totalPages);

    return PaginatedResponseModel<HiredEmployerModel>(
      success: success,
      message: message,
      data: parsed,
      currentPage: currentPage,
      totalPages: hasMore == false && parsed.isNotEmpty && totalPages <= 1
          ? currentPage
          : totalPages,
      totalCount: totalCount,
      extra: {
        'has_more': hasMore,
      },
    );
  }

  HiredEmployerModel _asHiredDisplay(HiredEmployerModel item) {
    return HiredEmployerModel(
      id: item.id,
      userName: item.userName,
      category: item.category,
      jobDetails: item.jobDetails,
      contactPhone: item.contactPhone,
      contactEmail: item.contactEmail,
      status: 'hired',
      statusLabel: 'Hired',
      cityName: item.cityName,
      stateName: item.stateName,
      profilePhoto: item.profilePhoto,
      hiredDateDisplay: item.hiredDateDisplay,
      address: item.address,
      locationLabel: item.locationLabel,
      experienceLabel: item.experienceLabel,
      qualification: item.qualification,
      createdAt: item.createdAt,
      hiredAt: item.hiredAt,
      contactHidden: item.contactHidden,
      availabilityTag: item.availabilityTag,
      isPremium: item.isPremium,
      premiumBadge: item.premiumBadge,
      raw: {
        ...item.raw,
        'status': 'hired',
        'status_label': 'Hired',
      },
    );
  }
}
