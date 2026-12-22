import 'dart:io';
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/user_model.dart';
import '../models/common_response_model.dart';
import '../storage/app_preferences.dart';

class AuthRepository extends BaseRepository {
  // ── Register flow ──────────────────────────────────────
  Future<CommonResponseModel<Map<String, dynamic>>> sendRegisterOtp(
      String mobile) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.registerSendOtp,
        data: {'mobile': mobile, 'terms_accepted': true},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> verifyRegisterOtp({
    required String mobile,
    required String otp,
    String? fcmId,
  }) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.registerVerifyOtp,
        data: {
          'mobile': mobile,
          'otp': otp,
          if (fcmId != null && fcmId.isNotEmpty) 'fcm_id': fcmId,
        },
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> resendRegisterOtp(
      String mobile) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.registerResendOtp,
        data: {'mobile': mobile, 'terms_accepted': true},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> registerProfile({
    required String mobile,
    required String fullName,
    required String email,
    required String address,
    required String cityId,
    required String localityId,
    String? localityType,
    required String idDocumentType,
    File? profilePhoto,
    File? panDocument,
    File? aadhaarFront,
    File? aadhaarBack,
  }) {
    return safeApiCall(() async {
      final fields = <String, dynamic>{
        'mobile': mobile,
        'full_name': fullName,
        'email': email,
        'address': address,
        'city_id': cityId,
        'locality_id': localityId,
        // Same as create-job: backend needs type to persist tehsil/village.
        'locality_type': (localityType != null && localityType.trim().isNotEmpty)
            ? localityType.trim()
            : 'tehsil',
        // Some API builds expect tehsil_id explicitly.
        'tehsil_id': localityId,
        'id_document_type': idDocumentType,
      };

      if (profilePhoto != null) {
        fields['profile_photo'] = await _multipartFromFile(
          profilePhoto.path,
          'profile_photo',
        );
      }

      if (idDocumentType == 'pan' && panDocument != null) {
        fields['pan_document'] = await _multipartFromFile(
          panDocument.path,
          'pan_document',
        );
      } else if (idDocumentType == 'aadhaar' &&
          aadhaarFront != null &&
          aadhaarBack != null) {
        fields['aadhaar_front_document'] = await _multipartFromFile(
          aadhaarFront.path,
          'aadhaar_front',
        );
        fields['aadhaar_back_document'] = await _multipartFromFile(
          aadhaarBack.path,
          'aadhaar_back',
        );
      }

      final formData = FormData.fromMap(fields);
      final res = await client.upload(
        ApiConstants.registerProfile,
        formData: formData,
      );
      final map = Map<String, dynamic>.from(res as Map);
      final rawData = map['data'];
      final data = rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};

      // Some APIs put auth flags at top-level next to `data`.
      const flagKeys = [
        'pending_admin_approval',
        'pending_approval',
        'can_login',
        'token',
        'token_type',
        'verification_status',
      ];
      for (final key in flagKeys) {
        if (map.containsKey(key) && !data.containsKey(key)) {
          data[key] = map[key];
        }
      }
      // Also check nested employer for verification_status.
      final employer = data['employer'];
      if (employer is Map &&
          !data.containsKey('verification_status') &&
          employer['verification_status'] != null) {
        data['verification_status'] = employer['verification_status'];
      }

      map['data'] = data;
      return CommonResponseModel.fromJson(
        map,
        (d) => d is Map ? Map<String, dynamic>.from(d) : null,
      );
    });
  }

  Future<MultipartFile> _multipartFromFile(String path, String baseName) async {
    final ext = _fileExtension(path);
    return MultipartFile.fromFile(path, filename: '$baseName.$ext');
  }

  String _fileExtension(String path) {
    final parts = path.split('.');
    if (parts.length < 2) return 'jpg';
    final ext = parts.last.toLowerCase();
    if (ext == 'pdf' ||
        ext == 'jpg' ||
        ext == 'jpeg' ||
        ext == 'png' ||
        ext == 'webp') {
      return ext == 'jpeg' ? 'jpg' : ext;
    }
    return 'jpg';
  }

  // ── Login flow ────────────────────────────────────────
  Future<CommonResponseModel<Map<String, dynamic>>> sendLoginOtp(
      String mobile) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.sendOtp,
        data: {'mobile': mobile, 'terms_accepted': true},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> verifyLoginOtp({
    required String mobile,
    required String otp,
    String? fcmId,
  }) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.verifyOtp,
        data: {
          'mobile': mobile,
          'otp': otp,
          if (fcmId != null && fcmId.isNotEmpty) 'fcm_id': fcmId,
        },
      );
      final map = Map<String, dynamic>.from(res as Map);
      final rawData = map['data'];
      final data = rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{};
      const flagKeys = [
        'pending_admin_approval',
        'pending_approval',
        'can_login',
        'token',
        'token_type',
        'verification_status',
        'profile_completed',
      ];
      for (final key in flagKeys) {
        if (map.containsKey(key) && !data.containsKey(key)) {
          data[key] = map[key];
        }
      }
      map['data'] = data;
      return CommonResponseModel.fromJson(
        map,
        (d) => d is Map ? Map<String, dynamic>.from(d) : null,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> resendLoginOtp(
      String mobile) {
    return safeApiCall(() async {
      final res = await client.post(
        ApiConstants.resendOtp,
        data: {'mobile': mobile, 'terms_accepted': true},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d as Map<String, dynamic>?,
      );
    });
  }

  Future<CommonResponseModel<Map<String, dynamic>>> getEmployerProfileRaw() {
    return safeApiCall(() async {
      // `/employer/profile` is 404 on this API — use dashboard.employer instead.
      final res = await client.get(
        ApiConstants.employerDashboard,
        queryParams: {'search': '', 'per_page': 1, 'page': 1},
      );
      final map = Map<String, dynamic>.from(res as Map);
      final data = map['data'];
      Map<String, dynamic>? employer;
      if (data is Map) {
        final dataMap = Map<String, dynamic>.from(data);
        if (dataMap['employer'] is Map) {
          employer = Map<String, dynamic>.from(dataMap['employer'] as Map);
        } else {
          employer = dataMap;
        }
      }
      return CommonResponseModel(
        success: map['success'] as bool? ?? employer != null,
        message: (map['message'] ?? '').toString(),
        data: employer,
      );
    });
  }

  Future<CommonResponseModel<UserModel>> getProfile() {
    return safeApiCall(() async {
      // `/employer/profile` route is missing (404) — derive from dashboard.
      final res = await client.get(
        ApiConstants.employerDashboard,
        queryParams: {'search': '', 'per_page': 1, 'page': 1},
      );
      final map = Map<String, dynamic>.from(res as Map);
      final data = map['data'];
      Map<String, dynamic>? employer;
      if (data is Map && data['employer'] is Map) {
        employer = Map<String, dynamic>.from(data['employer'] as Map);
      }
      return CommonResponseModel(
        success: map['success'] as bool? ?? employer != null,
        message: (map['message'] ?? '').toString(),
        data: employer != null ? UserModel.fromJson(employer) : null,
      );
    });
  }

  Future<CommonResponseModel<UserModel>> updateProfile(
      Map<String, dynamic> data) {
    return safeApiCall(() async {
      final res = await client.put(ApiConstants.updateProfile, data: data);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (d) => d != null ? UserModel.fromJson(d as Map<String, dynamic>) : null,
      );
    });
  }

  Future<void> logout() {
    return safeApiCall(() async {
      await client.post(ApiConstants.logout);
      AppPreferences.clearAll();
    });
  }
}
