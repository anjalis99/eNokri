import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'help_support_controller.dart';
import '../../localization/translation_keys.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/validators.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/common_button.dart';
import '../../widgets/common_text_field.dart';
import '../../widgets/employer_form_layout.dart';
import '../../widgets/employer_page_content.dart';

class HelpSupportScreen extends GetView<HelpSupportController> {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: employerFormAppBar(
        context,
        TKeys.helpSupport.tr,
        const AppBackButton(),
      ),
      body: EmployerPageContent(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final call = _quickAction(
                    icon: Icons.phone_outlined,
                    label: TKeys.callUs.tr,
                    subtitle: '+91 98765 43210',
                    onTap: () {},
                  );
                  final email = _quickAction(
                    icon: Icons.email_outlined,
                    label: TKeys.emailUs.tr,
                    subtitle: 'support@ohoenokri.com',
                    onTap: () {},
                  );
                  if (constraints.maxWidth < 340 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [call, email],
                    );
                  }
                  return Row(
                    spacing: 10,
                    children: [
                      Expanded(child: call),
                      Expanded(child: email),
                    ],
                  );
                },
              ),
              SizedBox(height: 24.h),
              // FAQs
              Semantics(
                header: true,
                child: Text(TKeys.faqTitle.tr, style: AppTextStyles.heading4),
              ),
              SizedBox(height: 12.h),
              Obx(
                () => Column(
                  children: List.generate(HelpSupportController.faqs.length, (
                    i,
                  ) {
                    final faq = HelpSupportController.faqs[i];
                    final isExpanded = controller.expandedFaq == i;
                    return Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      child: EmployerPanel(
                        padding: EdgeInsets.zero,
                        borderColor: isExpanded ? AppColors.primary : null,
                        child: ExpansionTile(
                          shape: const Border(),
                          collapsedShape: const Border(),
                          title: Text(
                            faq['q']!.tr,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          initiallyExpanded: isExpanded,
                          onExpansionChanged: (_) => controller.toggleFaq(i),
                          iconColor: AppColors.primary,
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                              child: Text(
                                faq['a']!.tr,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textSecondaryLight,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              SizedBox(height: 24.h),
              // Ticket Form
              Semantics(
                header: true,
                child: Text(
                  TKeys.raiseTicket.tr,
                  style: AppTextStyles.heading4,
                ),
              ),
              SizedBox(height: 12.h),
              EmployerPanel(
                child: Form(
                  key: controller.formKey,
                  child: Column(
                    children: [
                      AppTextField(
                        label: TKeys.ticketSubject.tr,
                        hint: TKeys.ticketSubjectHint.tr,
                        controller: controller.subjectCtrl,
                        validator: (v) =>
                            Validators.required(v, TKeys.ticketSubject.tr),
                      ),
                      SizedBox(height: 16.h),
                      AppTextField(
                        label: TKeys.ticketMessage.tr,
                        hint: TKeys.ticketMessageHint.tr,
                        controller: controller.messageCtrl,
                        maxLines: 5,
                        validator: (v) =>
                            Validators.minLength(v, 20, TKeys.ticketMessage.tr),
                      ),
                      SizedBox(height: 24.h),
                      Obx(
                        () => AppButton(
                          label: TKeys.submitTicket.tr,
                          isLoading: controller.isLoading,
                          onPressed: controller.submitTicket,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return EmployerPanel(
      onTap: onTap,
      color: AppColors.aboutPeach,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24.sp, color: AppColors.primary),
          SizedBox(height: 8.h),
          Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
