import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/skills_controller.dart';
import '../../themes/app_colors.dart';
import '../../services/app_settings_service.dart';
import '../../services/profile_completion_flow.dart';

class SkillsView extends GetView<SkillsController> {
  const SkillsView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: true,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // App Bar
              Row(
                children: [
                  IconButton(
                    padding: const EdgeInsets.all(16),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: AppColors.textDark,
                      size: 28,
                    ),
                    onPressed: ProfileCompletionFlow.handleBack,
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'skills_title'.tr,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 56),
                ],
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'skills_subtitle'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textGray,
                    height: 1.4,
                  ),
                ),
              ),
              Obx(() {
                final err = controller.selectionError.value;
                if (err.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Text(
                      err,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),

              // Skills list
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (controller.allSkills.isEmpty) {
                    return Center(
                      child: Text(
                        'no_skills_available'.tr,
                        style: TextStyle(
                          color: AppColors.textGray,
                          fontSize: 15,
                        ),
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 14,
                      children: controller.allSkills
                          .map(
                            (skill) => _SkillToggleChip(
                              label: skill.name,
                              isSelected: controller.selectedSkillIds.contains(
                                skill.id,
                              ),
                              onTap: () => controller.toggleSkill(skill.id),
                            ),
                          )
                          .toList(),
                    ),
                  );
                }),
              ),

              // Save Changes button
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Obx(
                    () => ElevatedButton(
                      onPressed: controller.isSaving.value
                          ? null
                          : controller.saveChanges,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppSettingsService.to.primaryColor.value,
                        foregroundColor: AppSettingsService.to.textInverseColor.value,
                        disabledBackgroundColor: AppSettingsService.to.primaryColor.value.withOpacity(
                          0.6,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 0,
                      ),
                      child: controller.isSaving.value
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppSettingsService.to.textInverseColor.value,
                              ),
                            )
                          : Text(
                              'save_changes'.tr,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkillToggleChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SkillToggleChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF2F2F2),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textGray,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              isSelected ? Icons.check : Icons.add,
              size: 18,
              color: isSelected ? Colors.white : AppColors.textGray,
            ),
          ],
        ),
      ),
    );
  }
}
