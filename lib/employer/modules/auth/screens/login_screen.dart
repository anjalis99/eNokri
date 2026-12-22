import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../routes/app_routes.dart';
import '../auth_controller.dart';
import 'employer_auth_page.dart';
import 'employer_mobile_auth_form.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Must live on State — a module-level GlobalKey survives logout and
  // reattaches to a disposed Element, causing EditableText 'attached' crashes.
  final _loginFormKey = GlobalKey<FormState>();

  late final EmployerAuthController controller;

  @override
  void initState() {
    super.initState();
    controller = EmployerAuthController.putFor(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    });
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
        if (Get.key.currentState?.canPop() ?? false) {
          Get.back();
        } else {
          Get.offAllNamed('/account-selection');
        }
      },
      child: EmployerMobileAuthForm(
        formKey: _loginFormKey,
        controller: controller,
        title: TKeys.loginTitle.tr,
        subtitle: TKeys.loginSubtitle.tr,
        accountPrompt: TKeys.noAccount.tr,
        alternateAction: TKeys.signUp.tr,
        onAlternate: () => Get.toNamed(AppRoutes.signup),
        onRequestOtp: controller.sendLoginOtp,
      ),
    );
    return page;
  }
}
