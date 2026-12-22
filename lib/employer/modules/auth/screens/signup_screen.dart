import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../../routes/app_routes.dart';
import '../auth_controller.dart';
import '../../../localization/translation_keys.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../utils/validators.dart';
import '../../../utils/form_focus_helper.dart';
import '../../../widgets/app_logo_widget.dart';
import '../../../widgets/auth_screen_background.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/common_text_field.dart';
import '../../../../core/session/account_type.dart';
import '../../../../shared/auth/auth_role_tabs.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _signupFormKey = GlobalKey<FormState>();

  late final EmployerAuthController controller;

  @override
  void initState() {
    super.initState();
    controller = EmployerAuthController.putFor(this);
  }

  @override
  void dispose() {
    controller.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        AppNavigator.back();
      },
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: true,
        body: AuthScreenBackground(
          showBackgroundImage: false,
          showBottomWave: true,
          backgroundOpacity: 0,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    AppNavigator.back();
                  },
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: keyboardOpen
                          ? const ClampingScrollPhysics()
                          : const NeverScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 16.h),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Form(
                          key: _signupFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const AppLogoSmall(width: 180),
                              SizedBox(height: 16.h),
                              const AuthRoleTabs(selected: AccountType.employer),
                              Text(
                                TKeys.employerRegisterTitle.tr,
                                style: AppTextStyles.heading1.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                TKeys.employerRegisterSubtitle.tr,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textSecondaryLight,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 18.h),
                              AuthFormCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AppTextField(
                                      label: TKeys.mobileNumber.tr,
                                      hint: '00000 00000',
                                      controller: controller.mobileCtrl,
                                      keyboardType: TextInputType.phone,
                                      prefixIcon: const IndiaMobilePrefix(),
                                      prefixIconConstraints:
                                          const BoxConstraints(
                                        minWidth: 0,
                                        minHeight: 0,
                                      ),
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(10),
                                      ],
                                      validator: Validators.mobile,
                                      textInputAction: TextInputAction.done,
                                    ),
                                    SizedBox(height: 8.h),
                                    Text(
                                      TKeys.otpSentInfo.tr,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textHintLight,
                                      ),
                                    ),
                                    SizedBox(height: 14.h),
                                    Obx(
                                      () => Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 22.w,
                                            height: 22.w,
                                            child: Checkbox(
                                              value: controller.termsAccepted,
                                              onChanged:
                                                  controller.setTermsAccepted,
                                              materialTapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ),
                                          SizedBox(width: 10.w),
                                          Expanded(
                                            child: Padding(
                                              padding: EdgeInsets.only(top: 2.h),
                                              child: Wrap(
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () => controller
                                                        .setTermsAccepted(
                                                      !controller
                                                          .termsAccepted,
                                                    ),
                                                    child: Text(
                                                      TKeys.agreeTerms.tr,
                                                      style: AppTextStyles
                                                          .bodySmall
                                                          .copyWith(
                                                        color: AppColors
                                                            .textSecondaryLight,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                  ),
                                                  GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () {
                                                      FocusManager.instance
                                                          .primaryFocus
                                                          ?.unfocus();
                                                      controller.openLegalPage(
                                                        pageKey:
                                                            'terms_and_conditions',
                                                        pageTitle: TKeys
                                                            .termsService.tr,
                                                      );
                                                    },
                                                    child: Text(
                                                      TKeys.termsService.tr,
                                                      style: AppTextStyles
                                                          .bodySmall
                                                          .copyWith(
                                                        color: AppColors
                                                            .secondary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        decoration:
                                                            TextDecoration
                                                                .underline,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    ' ${TKeys.andText.tr} ',
                                                    style: AppTextStyles
                                                        .bodySmall
                                                        .copyWith(
                                                      color: AppColors
                                                          .textSecondaryLight,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                  GestureDetector(
                                                    behavior:
                                                        HitTestBehavior.opaque,
                                                    onTap: () {
                                                      FocusManager.instance
                                                          .primaryFocus
                                                          ?.unfocus();
                                                      controller.openLegalPage(
                                                        pageKey:
                                                            'privacy_policy',
                                                        pageTitle: TKeys
                                                            .privacyPolicy.tr,
                                                      );
                                                    },
                                                    child: Text(
                                                      TKeys.privacyPolicy.tr,
                                                      style: AppTextStyles
                                                          .bodySmall
                                                          .copyWith(
                                                        color: AppColors
                                                            .secondary,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        decoration:
                                                            TextDecoration
                                                                .underline,
                                                        height: 1.35,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 16.h),
                                    Obx(
                                      () => AppButton(
                                        label: TKeys.getOtp.tr,
                                        isLoading: controller.isLoading,
                                        borderRadius: 10,
                                        onPressed: () {
                                          if (FormFocusHelper
                                              .validateAndFocus(
                                            _signupFormKey,
                                          )) {
                                            FocusManager.instance.primaryFocus
                                                ?.unfocus();
                                            controller.sendRegistrationOtp();
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 18.h),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    TKeys.haveAccount.tr,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textSecondaryLight,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                      Get.offAllNamed(AppRoutes.login);
                                    },
                                    child: Text(
                                      TKeys.login.tr,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.secondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
