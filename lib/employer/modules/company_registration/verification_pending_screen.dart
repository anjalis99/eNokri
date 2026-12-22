import 'package:flutter/material.dart';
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
import '../../widgets/employer_form_layout.dart';
import '../../widgets/auth_screen_background.dart';

class VerificationPendingScreen extends StatefulWidget {
  const VerificationPendingScreen({super.key});

  @override
  State<VerificationPendingScreen> createState() =>
      _VerificationPendingScreenState();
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
        child: EmployerFormScroll(
          centerWhenShort: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 88, child: AppLogoSmall()),
              const SizedBox(height: 24),
              AuthFormCard(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: _verified
                          ? AppColors.successLight
                          : AppColors.warningLight,
                      foregroundColor: _verified
                          ? AppColors.success
                          : AppColors.warning,
                      child: Icon(
                        _verified
                            ? Icons.verified_outlined
                            : Icons.access_time_rounded,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        _verified
                            ? 'company_verified'.tr
                            : TKeys.verificationPending.tr,
                        style: AppTextStyles.heading2,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _feedback ?? TKeys.verificationPendingMsg.tr,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      label: TKeys.checkStatus.tr,
                      isLoading: _checking,
                      onPressed: _checkStatus,
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: TKeys.logout.tr,
                      isOutlined: true,
                      onPressed: () => SessionManager.logoutEmployer(
                        destination: AppRoutes.login,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
