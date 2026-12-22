import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../core/session/session_manager.dart';
import '../../repositories/profile_repository.dart';
import '../../storage/app_preferences.dart';
import '../../utils/helpers.dart';
import '../../localization/translation_keys.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_logo_widget.dart';
import '../../widgets/common_button.dart';

class VerificationPendingScreen extends StatefulWidget {
  const VerificationPendingScreen({super.key});

  @override
  State<VerificationPendingScreen> createState() => _VerificationPendingScreenState();
}

class _VerificationPendingScreenState extends State<VerificationPendingScreen> {
  final _repository = ProfileRepository();
  bool _checking = false;
  bool _verified = false;
  String? _feedback;

  Future<void> _checkStatus() async {
    if (_checking) return;
    if (!AppPreferences.isLoggedIn()) {
      SessionManager.logoutEmployer(destination: AppRoutes.login);
      return;
    }
    setState(() => _checking = true);
    final token = AppPreferences.getToken();
    try {
      final result = await _repository.getCompanyProfile();
      if (!mounted || token != AppPreferences.getToken()) return;
      final data = result.data;
      if (!result.success || data == null) {
        setState(() => _feedback = result.message.isEmpty
            ? TKeys.somethingWentWrong.tr
            : result.message);
        return;
      }
      final company = data['company'] is Map ? data['company'] as Map : data;
      final status = company['verification_status']?.toString().trim().toLowerCase();
      final verified = Helpers.asBool(company['is_verified']) ||
          status == 'verified' || status == 'approved';
      AppPreferences.saveCompanyData(Map<String, dynamic>.from(company));
      AppPreferences.setCompanyVerified(verified);
      setState(() {
        _verified = verified;
        _feedback = verified
            ? 'company_verification_complete'.tr
            : (status == 'rejected' ? TKeys.rejected.tr : TKeys.verificationPendingMsg.tr);
      });
    } catch (_) {
      if (mounted) setState(() => _feedback = TKeys.somethingWentWrong.tr);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.all(32.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AppLogoSmall(),
                    SizedBox(height: 48.h),
                    Container(
                      width: 100.w,
                      height: 100.w,
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.access_time_rounded,
                        size: 52.sp,
                        color: AppColors.warning,
                      ),
                    ),
                    SizedBox(height: 28.h),
                    Text(
                      _verified ? 'company_verified'.tr : TKeys.verificationPending.tr,
                      style: AppTextStyles.heading2,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      _feedback ?? TKeys.verificationPendingMsg.tr,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 48.h),
                    AppButton(
                      label: TKeys.checkStatus.tr,
                      isLoading: _checking,
                      onPressed: _checkStatus,
                    ),
                    SizedBox(height: 16.h),
                    AppButton(
                      label: TKeys.logout.tr,
                      isOutlined: true,
                      onPressed: () => SessionManager.logoutEmployer(destination: AppRoutes.login),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
