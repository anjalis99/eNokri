import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/premium_controller.dart';
import '../../themes/app_colors.dart';
import '../../utils/premium_format.dart';

class PremiumSuccessView extends StatelessWidget {
  const PremiumSuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    // Per-route args: Get.arguments points at whichever route is on top.
    final raw = ModalRoute.of(context)?.settings.arguments;
    final args =
        raw is PremiumSuccessArgs ? raw : const PremiumSuccessArgs(planName: '');
    final expires = PremiumFormat.date(args.expiresAt);

    return PopScope(
      canPop: true,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 110,
                  height: 110,
                  decoration: const BoxDecoration(
                    color: AppColors.premiumGoldBg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.workspace_premium,
                    size: 64,
                    color: AppColors.premiumGold,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'premium_now_premium'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                if (args.planName.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    args.planName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.premiumGoldDark,
                    ),
                  ),
                ],
                if (expires.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'premium_valid_till'.trParams({'date': expires}),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
                if (args.message.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    args.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textLabel,
                    ),
                  ),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'premium_done'.tr,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
