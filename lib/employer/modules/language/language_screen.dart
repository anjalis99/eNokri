import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../controllers/language_controller.dart';
import '../../localization/translation_keys.dart';
import '../../routes/app_routes.dart';
import '../../storage/app_preferences.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../widgets/app_logo_widget.dart';
import '../../widgets/auth_screen_background.dart';
import '../../widgets/common_button.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String _selectedLang = 'hi';
  bool _fromApp = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    // Opened from inside the app (profile/dashboard) OR already logged in
    if ((args is Map && args['fromApp'] == true) ||
        AppPreferences.isLoggedIn()) {
      _fromApp = true;
    }
    // Pre-select saved/current language (default Hindi)
    _selectedLang = LanguageController.to.locale.languageCode;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        AppNavigator.back();
      },
      child: Scaffold(
        extendBody: true,
        body: AuthScreenBackground(
          safeTop: true,
          safeBottom: true,
          useGradient: true,
          showBottomWave: true,
          backgroundOpacity: 0,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final waveReserve =
                  AuthScreenBackground.waveHeightFor(context) * 0.3;
              return Column(
                children: [
                  if (_fromApp)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                        onPressed: () => AppNavigator.back(),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24.w,
                        _fromApp ? 8.h : 32.h,
                        24.w,
                        waveReserve,
                      ),
                      child: Column(
                        children: [
                          const AppLogoSmall(width: 200),
                          SizedBox(height: 40.h),
                          Text(
                            TKeys.selectLanguage.tr,
                            style: AppTextStyles.heading1.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimaryLight,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 10.h),
                          Text(
                            TKeys.selectLanguageSubtitle.tr,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondaryLight,
                              height: 1.45,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 36.h),
                          _LanguageOption(
                            flagEmoji: '🇬🇧',
                            label: TKeys.english.tr,
                            isSelected: _selectedLang == 'en',
                            onTap: () => setState(() => _selectedLang = 'en'),
                          ),
                          SizedBox(height: 14.h),
                          _LanguageOption(
                            flagEmoji: '🇮🇳',
                            label: TKeys.hindi.tr,
                            isSelected: _selectedLang == 'hi',
                            onTap: () => setState(() => _selectedLang = 'hi'),
                          ),
                          const Spacer(),
                          AppButton(
                            label: TKeys.continueText.tr,
                            onPressed: _onContinue,
                            borderRadius: 14,
                          ),
                          SizedBox(height: 8.h),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _onContinue() {
    final langController = LanguageController.to;

    // Apply the locale change first
    if (_selectedLang == 'en') {
      langController.changeLanguage('en', 'US');
    } else {
      langController.changeLanguage('hi', 'IN');
    }

    // Logged-in / in-app users stay inside — only first-time onboarding goes to login
    final stayInApp = _fromApp || AppPreferences.isLoggedIn();
    if (stayInApp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.key.currentState?.canPop() ?? false) {
          Get.back();
        }
      });
    } else {
      AppPreferences.setOnboarded(true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.offAllNamed(AppRoutes.login);
      });
    }
  }
}

class _LanguageOption extends StatelessWidget {
  final String flagEmoji;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.flagEmoji,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.borderLight,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: isSelected
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF000000).withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceLight,
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Text(
                flagEmoji,
                style: TextStyle(fontSize: 22.sp),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimaryLight,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24.w,
              height: 24.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color:
                      isSelected ? AppColors.primary : AppColors.borderLight,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? Icon(
                      Icons.check_rounded,
                      size: 15.sp,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
