import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/internet_controller.dart';
import '../themes/app_colors.dart';
import 'app_button.dart';

/// Full-screen blocking overlay shown when the device has no internet.
/// Mounted via [GetMaterialApp.builder] so the navigation stack is preserved.
class NoInternetScreen extends StatelessWidget {
  const NoInternetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final net = Get.find<InternetController>();

    return Material(
      color: AppColors.screenBackground,
      child: PopScope(
        canPop: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              children: [
                const Spacer(flex: 2),
                Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.wifi_off_rounded,
                    size: 64,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'no_internet_title'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'no_internet_subtitle'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: AppColors.textGray,
                  ),
                ),
                const SizedBox(height: 36),
                Obx(
                  () => AppButton(
                    text: 'retry'.tr,
                    backgroundColor: AppColors.orange,
                    isLoading: net.isChecking.value,
                    onPressed: () => net.checkConnection(showLoader: true),
                  ),
                ),
                const Spacer(flex: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
