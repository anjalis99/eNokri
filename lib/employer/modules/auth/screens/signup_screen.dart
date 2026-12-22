import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/app_navigator.dart';
import '../auth_controller.dart';
import 'employer_auth_page.dart';
import 'employer_mobile_auth_form.dart';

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
    final page = EmployerAuthPage(
      onBack: () {
        FocusManager.instance.primaryFocus?.unfocus();
        AppNavigator.back();
      },
      child: EmployerMobileAuthForm(
        formKey: _signupFormKey,
        controller: controller,
        title: TKeys.employerRegisterTitle.tr,
        subtitle: TKeys.employerRegisterSubtitle.tr,
        accountPrompt: TKeys.haveAccount.tr,
        alternateAction: TKeys.login.tr,
        onAlternate: () => Get.offAllNamed(AppRoutes.login),
        onRequestOtp: controller.sendRegistrationOtp,
      ),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        AppNavigator.back();
      },
      child: page,
    );
  }
}
