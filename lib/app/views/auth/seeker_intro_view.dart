import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/app_pages.dart';
import '../../themes/app_colors.dart';
import '../../../shared/guidance/how_it_works_step_row.dart';
import '../../../shared/guidance/role_intro_scaffold.dart';

class SeekerIntroView extends StatelessWidget {
  const SeekerIntroView({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleIntroScaffold(
      accent: AppColors.orange,
      heading: 'seeker_intro_heading'.tr,
      description: 'seeker_intro_description'.tr,
      benefits: [
        BenefitPointData(
          icon: Icons.person_outline_rounded,
          title: 'seeker_intro_benefit_profile_title'.tr,
          description: 'seeker_intro_benefit_profile_desc'.tr,
        ),
        BenefitPointData(
          icon: Icons.location_on_outlined,
          title: 'seeker_intro_benefit_nearby_title'.tr,
          description: 'seeker_intro_benefit_nearby_desc'.tr,
        ),
        BenefitPointData(
          icon: Icons.description_outlined,
          title: 'seeker_intro_benefit_details_title'.tr,
          description: 'seeker_intro_benefit_details_desc'.tr,
        ),
        BenefitPointData(
          icon: Icons.send_outlined,
          title: 'seeker_intro_benefit_apply_title'.tr,
          description: 'seeker_intro_benefit_apply_desc'.tr,
        ),
        BenefitPointData(
          icon: Icons.track_changes_outlined,
          title: 'seeker_intro_benefit_track_title'.tr,
          description: 'seeker_intro_benefit_track_desc'.tr,
        ),
      ],
      howItWorksTitle: 'seeker_intro_how_it_works'.tr,
      steps: [
        HowItWorksStep(
          title: 'seeker_intro_step_register_title'.tr,
          description: 'seeker_intro_step_register_desc'.tr,
        ),
        HowItWorksStep(
          title: 'seeker_intro_step_profile_title'.tr,
          description: 'seeker_intro_step_profile_desc'.tr,
        ),
        HowItWorksStep(
          title: 'seeker_intro_step_find_title'.tr,
          description: 'seeker_intro_step_find_desc'.tr,
        ),
        HowItWorksStep(
          title: 'seeker_intro_step_view_title'.tr,
          description: 'seeker_intro_step_view_desc'.tr,
        ),
        HowItWorksStep(
          title: 'seeker_intro_step_apply_title'.tr,
          description: 'seeker_intro_step_apply_desc'.tr,
        ),
        HowItWorksStep(
          title: 'seeker_intro_step_track_title'.tr,
          description: 'seeker_intro_step_track_desc'.tr,
        ),
      ],
      primaryCtaLabel: 'seeker_intro_register_cta'.tr,
      onPrimaryCta: () => Get.toNamed(Routes.register),
      secondaryCtaLabel: 'seeker_intro_login_cta'.tr,
      onSecondaryCta: () => Get.toNamed(Routes.login),
    );
  }
}
