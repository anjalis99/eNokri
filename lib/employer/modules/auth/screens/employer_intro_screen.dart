import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/common_button.dart';
import '../../../../shared/guidance/how_it_works_step_row.dart';
import '../../../../shared/guidance/role_intro_scaffold.dart';

class EmployerIntroScreen extends StatelessWidget {
  const EmployerIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleIntroScaffold(
      accent: AppColors.primary,
      heading: TKeys.employerIntroHeading.tr,
      description: TKeys.employerIntroDescription.tr,
      benefits: [
        BenefitPointData(
          icon: Icons.business_outlined,
          title: TKeys.employerIntroBenefitProfileTitle.tr,
          description: TKeys.employerIntroBenefitProfileDesc.tr,
        ),
        BenefitPointData(
          icon: Icons.post_add_outlined,
          title: TKeys.employerIntroBenefitPostTitle.tr,
          description: TKeys.employerIntroBenefitPostDesc.tr,
        ),
        BenefitPointData(
          icon: Icons.near_me_outlined,
          title: TKeys.employerIntroBenefitReachTitle.tr,
          description: TKeys.employerIntroBenefitReachDesc.tr,
        ),
        BenefitPointData(
          icon: Icons.people_outline_rounded,
          title: TKeys.employerIntroBenefitFindTitle.tr,
          description: TKeys.employerIntroBenefitFindDesc.tr,
        ),
        BenefitPointData(
          icon: Icons.work_outline_rounded,
          title: TKeys.employerIntroBenefitManageJobsTitle.tr,
          description: TKeys.employerIntroBenefitManageJobsDesc.tr,
        ),
        BenefitPointData(
          icon: Icons.assignment_outlined,
          title: TKeys.employerIntroBenefitManageAppsTitle.tr,
          description: TKeys.employerIntroBenefitManageAppsDesc.tr,
        ),
      ],
      howItWorksTitle: TKeys.employerIntroHowItWorks.tr,
      steps: [
        HowItWorksStep(
          title: TKeys.employerIntroStepRegisterTitle.tr,
          description: TKeys.employerIntroStepRegisterDesc.tr,
        ),
        HowItWorksStep(
          title: TKeys.employerIntroStepCompanyTitle.tr,
          description: TKeys.employerIntroStepCompanyDesc.tr,
        ),
        HowItWorksStep(
          title: TKeys.employerIntroStepPostTitle.tr,
          description: TKeys.employerIntroStepPostDesc.tr,
        ),
        HowItWorksStep(
          title: TKeys.employerIntroStepReceiveTitle.tr,
          description: TKeys.employerIntroStepReceiveDesc.tr,
        ),
        HowItWorksStep(
          title: TKeys.employerIntroStepReviewTitle.tr,
          description: TKeys.employerIntroStepReviewDesc.tr,
        ),
        HowItWorksStep(
          title: TKeys.employerIntroStepHireTitle.tr,
          description: TKeys.employerIntroStepHireDesc.tr,
        ),
      ],
      primaryCtaLabel: TKeys.employerIntroRegisterCta.tr,
      onPrimaryCta: () => Get.toNamed(AppRoutes.signup),
      primaryButtonBuilder: (label, onPressed) => AppButton(
        label: label,
        onPressed: onPressed,
        backgroundColor: AppColors.primaryDark,
      ),
      secondaryCtaLabel: TKeys.employerIntroLoginCta.tr,
      onSecondaryCta: () => Get.toNamed(AppRoutes.login),
    );
  }
}
