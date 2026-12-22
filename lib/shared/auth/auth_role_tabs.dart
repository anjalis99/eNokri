import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_pages.dart';
import '../../app/services/app_settings_service.dart';
import '../../app/themes/app_colors.dart';
import '../../core/session/account_type.dart';
import '../../employer/routes/app_routes.dart';

/// Job Seeker | Employer switcher for existing auth screens.
/// Switching replaces the current auth route — it does not merge APIs.
class AuthRoleTabs extends StatelessWidget {
  final AccountType selected;

  const AuthRoleTabs({super.key, required this.selected});

  void _select(AccountType type) {
    if (type == selected) return;
    if (type == AccountType.user) {
      Get.offNamed(Routes.login);
    } else {
      Get.offNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    Color primary = AppColors.primary;
    if (Get.isRegistered<AppSettingsService>()) {
      primary = Get.find<AppSettingsService>().primaryColor.value;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.inputBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              Expanded(
                child: _TabChip(
                  label: 'tab_job_seeker'.tr,
                  selected: selected == AccountType.user,
                  color: primary,
                  onTap: () => _select(AccountType.user),
                ),
              ),
              Expanded(
                child: _TabChip(
                  label: 'tab_employer'.tr,
                  selected: selected == AccountType.employer,
                  color: primary,
                  onTap: () => _select(AccountType.employer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textGray,
          ),
        ),
      ),
    );
  }
}
