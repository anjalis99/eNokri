import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../themes/app_colors.dart';
import '../utils/premium_format.dart';

/// Profile card: Premium status for members, upgrade prompt for others.
class PremiumProfileCard extends StatelessWidget {
  final bool isPremium;
  final String? planName;
  final String? expiresAt;
  final VoidCallback onTap;

  const PremiumProfileCard({
    super.key,
    required this.isPremium,
    this.planName,
    this.expiresAt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return isPremium ? _buildMember() : _buildUpgrade();
  }

  Widget _buildMember() {
    final expires = PremiumFormat.date(expiresAt);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFF6DC), Color(0xFFFFE9AE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.premiumGold.withAlpha(150)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium,
                  color: AppColors.premiumGold,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'premium_member'.tr,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.premiumGoldDark,
                      ),
                    ),
                    if (planName?.trim().isNotEmpty == true) ...[
                      const SizedBox(height: 2),
                      Text(
                        planName!.trim(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                    if (expires.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'premium_valid_till'.trParams({'date': expires}),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.premiumGoldDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpgrade() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.premiumGoldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.premiumGold.withAlpha(65)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'premium_upgrade_title'.tr,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'premium_upgrade_subtitle'.tr,
                style: const TextStyle(fontSize: 12, color: AppColors.textLabel),
              ),
            ],
          );
          final button = FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.premiumGoldDark,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('premium_view_plans'.tr, textAlign: TextAlign.center),
          );
          if (constraints.maxWidth < 250 ||
              MediaQuery.textScalerOf(context).scale(13) > 17) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [copy, const SizedBox(height: 8), button],
            );
          }
          return Row(
            children: [
              Expanded(flex: 3, child: copy),
              const SizedBox(width: 10),
              Flexible(flex: 2, child: button),
            ],
          );
        },
      ),
    );
  }
}
