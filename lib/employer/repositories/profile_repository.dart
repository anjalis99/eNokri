import 'dart:io';
import 'package:dio/dio.dart';
import '../../shared/notification_inbox.dart';
import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/company_model.dart';
import '../models/common_response_model.dart';
import '../models/notification_model.dart';
import '../network/api_exception.dart';

class ProfileRepository extends BaseRepository {
  Future<CommonResponseModel<Map<String, dynamic>>> updatePersonalInfo({
    required String name,
    required String email,
    required String mobile,
    String? address,
    int? cityId,
    int? localityId,
    String? localityType,
    File? photoFile,
  }) {
    return safeApiCall(() async {
      final fields = <String, dynamic>{
        'name': name,
        'email': email,
        'mobile': mobile,
      };
      if (address != null && address.isNotEmpty) {
        fields['address'] = address;
      }
      if (cityId != null) {
        fields['city_id'] = cityId.toString();
      }
      if (localityId != null) {
        fields['locality_id'] = localityId.toString();
        fields['tehsil_id'] = localityId.toString();
        fields['locality_type'] =
            (localityType != null && localityType.trim().isNotEmpty)
                ? localityType.trim()
                : 'tehsil';
      }
      if (photoFile != null) {
        fields['profile_photo'] = await MultipartFile.fromFile(
          photoFile.path,
          filename: 'profile_photo.jpg',
        );
      }
      final formData = FormData.fromMap(fields);
      final res = await client.upload(
        ApiConstants.personalUpdate,
        formData: formData,
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getHrProfile() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.hrProfile);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> updateHrProfile(
      Map<String, dynamic> data) {
    return safeApiCall(() async {
      final res = await client.put(ApiConstants.hrUpdate, data: data);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d is Map<String, dynamic> ? d : null,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getCompanyProfile() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.companyProfile);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> updateCompanyProfile({
    required String companyName,
    required int industryCategoryId,
    required String mobile,
    required String email,
    required String companyAddress,
    required String companySize,
    required String companyDescription,
    String? website,
    File? logoFile,
  }) {
    return safeApiCall(() async {
      final fields = <MapEntry<String, dynamic>>[
        MapEntry('company_name', companyName),
        MapEntry('industry_category_id', industryCategoryId.toString()),
        MapEntry('mobile', mobile),
        MapEntry('email', email),
        MapEntry('company_address', companyAddress),
        MapEntry('company_size', companySize),
        MapEntry('company_description', companyDescription),
        if (website != null && website.isNotEmpty) MapEntry('website', website),
      ];
      final formData = logoFile != null
          ? FormData.fromMap({
              for (final e in fields) e.key: e.value,
              'company_logo': await MultipartFile.fromFile(logoFile.path),
            })
          : FormData.fromMap({for (final e in fields) e.key: e.value});
      final res =
          await client.upload(ApiConstants.companyProfileUpdate, formData: formData);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<List<Map<String, dynamic>>>> getIndustryCategories() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.industryTypes);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) {
          // Response: { "industry_categories": [...] }
          if (d is Map) {
            final list = d['industry_categories'];
            if (list is List) {
              return list.map((e) => e as Map<String, dynamic>).toList();
            }
          }
          if (d is List) {
            return d.map((e) => e as Map<String, dynamic>).toList();
          }
          return <Map<String, dynamic>>[];
        },
      );
    });
  }

  Future<CommonResponseModel<CompanyModel>> registerCompany(
      Map<String, dynamic> data) {
    return safeApiCall(() async {
      final res = await client.post(ApiConstants.companyRegister, data: data);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d != null
            ? CompanyModel.fromJson(d as Map<String, dynamic>)
            : null,
      );
    });
  }

  Future<CommonResponseModel<CompanyModel>> updateCompany(
      Map<String, dynamic> data) {
    return safeApiCall(() async {
      final res = await client.put(ApiConstants.updateCompany, data: data);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d != null
            ? CompanyModel.fromJson(d as Map<String, dynamic>)
            : null,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getSavedCandidates({
    int page = 1,
    int perPage = 15,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.savedCandidates,
        queryParams: {'page': page, 'per_page': perPage},
      );
      final body = res as Map<String, dynamic>;
      return CommonResponseModel.fromJson(body, (data) {
        final paging = body['pagination'] ?? body['meta'];
        return switch (data) {
          Map value => {
              if (paging is Map) 'pagination': paging,
              ...Map<String, dynamic>.from(value),
            },
          List value => {
              if (paging is Map) 'pagination': paging,
              'items': value,
            },
          _ => null,
        };
      });
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> uploadFile(
      String endpoint, FormData formData) {
    return safeApiCall(() async {
      final res = await client.upload(endpoint, formData: formData);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<NotificationPage<NotificationModel>> getNotifications(
      {int page = 1, int perPage = 20}) async {
    final response = await client.get(
      ApiConstants.notifications,
      queryParams: {'page': page, 'per_page': perPage},
    );
    if (response is! Map || notificationFlag(response['success']) == false) {
      throw ApiException.unknown(
        response is Map ? response['message']?.toString() : null,
      );
    }
    return parseNotificationPage(
      response,
      perPage: perPage,
      fromJson: NotificationModel.fromJson,
      isRead: (item) => item.isRead,
    );
  }

  Future<CommonResponseModel<void>> markNotificationRead(String id) {
    return safeApiCall(() async {
      return _notificationWriteResult(
        await client.post(ApiConstants.markNotificationRead(id)),
      );
    });
  }

  Future<CommonResponseModel<void>> markAllNotificationsRead() {
    return safeApiCall(() async {
      return _notificationWriteResult(await client.post(ApiConstants.markAllRead));
    });
  }

  Future<int> clearAllNotifications(String token) async {
    final response = await client.postForEmployerSession(
      ApiConstants.clearAllNotifications,
      token: token,
      data: {'confirm': true},
    );
    if (response is Map && notificationFlag(response['success']) == true) {
      final count = notificationUnreadCount(response);
      if (count != null) return count;
    }
    throw ApiException.unknown();
  }

  Future<int?> getNotificationUnreadCount() async {
    final response = await client.get(ApiConstants.notificationsUnread);
    return response is Map && notificationFlag(response['success']) != false
        ? notificationUnreadCount(response)
        : null;
  }

  CommonResponseModel<void> _notificationWriteResult(dynamic response) {
    if (response == null || response == '') {
      return const CommonResponseModel(success: true, message: '');
    }
    if (response is! Map) throw ApiException.unknown();
    return CommonResponseModel<void>(
      success: notificationFlag(response['success']) != false,
      message: response['message']?.toString() ?? '',
    );
  }

  Future<CommonResponseModel<DashboardModel>> getDashboardStats() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.dashboardStats);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d != null
            ? DashboardModel.fromJson(d as Map<String, dynamic>)
            : null,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getEmployerDashboard({
    String search = '',
    int page = 1,
    int perPage = 15,
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.employerDashboard,
        queryParams: {'search': search, 'per_page': perPage, 'page': page},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }
}
