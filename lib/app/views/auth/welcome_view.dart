import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../shared/auth/brand_wordmark.dart';
import '../../constants/app_assets.dart';
import '../../routes/app_pages.dart';
import '../../themes/app_colors.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final hPad = (size.width * 0.06).clamp(20.0, 28.0);
    final imageHeight = (size.height * 0.30).clamp(168.0, 280.0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        SystemNavigator.pop();
      },
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  SizedBox(height: padding.top + 16),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: hPad * 0.5),
                    child: const BrandWordmark(),
                  ),
                  SizedBox(height: size.height * 0.012),
                  // Full-bleed illustration — no side inset on any device.
                  SizedBox(
                    width: size.width,
                    height: imageHeight,
                    child: Image.asset(
                      AppAssets.welcomeVillage,
                      width: size.width,
                      height: imageHeight,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ],
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  hPad + padding.left,
                  16,
                  hPad + padding.right,
                  16 + padding.bottom,
                ),
                child: Column(
                  children: [
                    Text(
                      'welcome_platform_title'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: (size.width * 0.048).clamp(16.0, 20.0),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _AudienceRow(
                      color: AppColors.orange,
                      icon: Icons.person,
                      title: 'welcome_seeker_title'.tr,
                      subtitle: 'welcome_seeker_subtitle'.tr,
                    ),
                    const SizedBox(height: 14),
                    _AudienceRow(
                      color: const Color(0xFF2E9B5C),
                      icon: Icons.apartment_rounded,
                      title: 'welcome_employer_title'.tr,
                      subtitle: 'welcome_employer_subtitle'.tr,
                    ),
                    const SizedBox(height: 16),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Get.toNamed(Routes.accountSelection);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orange,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'welcome_get_started'.tr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AudienceRow extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;

  const _AudienceRow({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textGray,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
