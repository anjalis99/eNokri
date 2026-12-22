import 'package:get/get.dart';
import '../../localization/translation_keys.dart';
import '../../core/base_controller.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';
import '../../repositories/profile_repository.dart';
import '../../storage/app_preferences.dart';
import '../../../core/session/session_manager.dart';

class ProfileController extends BaseController {
  static ProfileController get to => Get.find();

  final _authRepo = AuthRepository();
  final _profileRepo = ProfileRepository();

  final _user = Rxn<UserModel>();
  final _company = Rxn<Map<String, dynamic>>();

  final headerName = ''.obs;
  final headerPhoto = RxnString();
  final headerMobile = ''.obs;

  UserModel? get user => _user.value;
  Map<String, dynamic>? get company => _company.value;

  @override
  void onInit() {
    super.onInit();
    syncHeaderFromCache();
    loadProfile();
  }

  void syncHeaderFromCache() {
    final cached = AppPreferences.getUserData() ?? {};
    headerName.value =
        _user.value?.name ??
        cached['display_name'] as String? ??
        cached['name'] as String? ??
        cached['full_name'] as String? ??
        TKeys.employer.tr;
    headerPhoto.value =
        _user.value?.profilePhoto ??
        cached['profile_photo'] as String? ??
        cached['company_logo'] as String?;
    headerMobile.value =
        cached['mobile_display'] as String? ??
        (_user.value?.mobile != null && _user.value!.mobile.isNotEmpty
            ? '+91 ${_user.value!.mobile}'
            : '');
  }

  Future<void> loadProfile({bool showLoading = true}) async {
    if (showLoading) setLoading();
    try {
      final userResult = await _authRepo.getProfile();
      if (isClosed) return;
      _user.value = userResult.data;
      syncHeaderFromCache();

      if (userResult.data?.companyId != null) {
        final companyResult = await _profileRepo.getCompanyProfile();
        if (isClosed) return;
        _company.value = companyResult.data;
        if (companyResult.data != null) {
          AppPreferences.saveCompanyData(companyResult.data!);
        }
      }
      if (showLoading) setSuccess();
    } catch (_) {
      if (isClosed) return;
      // Profile endpoint may be unavailable — keep cached header, no toast.
      syncHeaderFromCache();
      if (showLoading) setSuccess();
    }
  }

  /// Updates the local user model so the profile screen rebuilds immediately.
  /// Works even if the API hasn't returned yet (_user is null).
  void applyPersonalUpdate({
    required String name,
    String? email,
    String? profilePhoto,
    String? address,
  }) {
    if (_user.value != null) {
      _user.value = _user.value!.copyWith(
        name: name,
        email: email,
        address: address,
        profilePhoto: profilePhoto,
      );
    } else {
      final cached = AppPreferences.getUserData() ?? {};
      _user.value = UserModel(
        id: cached['id'] as String? ?? '',
        mobile: cached['mobile'] as String? ?? '',
        name: name,
        email: email ?? cached['email'] as String?,
        address: address ?? cached['address'] as String?,
        profilePhoto: profilePhoto ?? cached['profile_photo'] as String?,
        isProfileComplete: cached['is_profile_complete'] as bool? ?? true,
        isCompanyRegistered:
            cached['is_company_registered'] as bool? ?? false,
        isCompanyVerified: cached['is_company_verified'] as bool? ?? false,
        companyId: cached['company_id'] as String?,
      );
    }
    headerName.value = name;
    if (email != null) {
      final cached = AppPreferences.getUserData() ?? {};
      cached['email'] = email;
    }
    if (profilePhoto != null && profilePhoto.isNotEmpty) {
      headerPhoto.value = profilePhoto;
    }
  }

  void applyCompanyUpdate({String? companyName, String? logoUrl}) {
    if (companyName != null && companyName.isNotEmpty) {
      final current = Map<String, dynamic>.from(_company.value ?? {});
      current['company_name'] = companyName;
      _company.value = current;
    }
    if (logoUrl != null && logoUrl.isNotEmpty) {
      headerPhoto.value = logoUrl;
    }
  }

  Future<void> logout() async {
    try {
      await _authRepo.logout();
    } catch (_) {}
    SessionManager.logoutEmployer();
  }
}
