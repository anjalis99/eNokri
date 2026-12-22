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

class HelpSupportScreen extends GetView<HelpSupportController> {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(TKeys.helpSupport.tr, style: AppTextStyles.heading4),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: _quickAction(
                    icon: Icons.phone_outlined,
                    label: TKeys.callUs.tr,
                    subtitle: '+91 98765 43210',
                    onTap: () {},
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _quickAction(
                    icon: Icons.email_outlined,
                    label: TKeys.emailUs.tr,
                    subtitle: 'support@ohoenokri.com',
                    onTap: () {},
                  ),
                ),
              ],
            ),
            SizedBox(height: 24.h),
            // FAQs
            Text(TKeys.faqTitle.tr, style: AppTextStyles.heading4),
            SizedBox(height: 12.h),
            Obx(() => Column(
                  children: List.generate(
                    HelpSupportController.faqs.length,
                    (i) {
                      final faq = HelpSupportController.faqs[i];
                      final isExpanded = controller.expandedFaq == i;
                      return Container(
                        margin: EdgeInsets.only(bottom: 8.h),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isExpanded
                                ? AppColors.primary
                                : AppColors.borderLight,
                          ),
                        ),
                        child: ExpansionTile(
                          title: Text(faq['q']!.tr,
                              style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w500)),
                          initiallyExpanded: isExpanded,
                          onExpansionChanged: (_) =>
                              controller.toggleFaq(i),
                          iconColor: AppColors.primary,
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                              child: Text(faq['a']!.tr,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textSecondaryLight,
                                    height: 1.5,
                                  )),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )),
            SizedBox(height: 24.h),
            // Ticket Form
            Text(TKeys.raiseTicket.tr, style: AppTextStyles.heading4),
            SizedBox(height: 12.h),
            Form(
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
                  Obx(() => AppButton(
                        label: TKeys.submitTicket.tr,
                        isLoading: controller.isLoading,
                        onPressed: controller.submitTicket,
                      )),
                ],
              ),
            ),
            SizedBox(height: 24.h),
          ],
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 24.sp, color: AppColors.primary),
            SizedBox(height: 8.h),
            Text(label,
                style: AppTextStyles.bodyMedium
                    .copyWith(fontWeight: FontWeight.w600)),
            Text(subtitle,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
