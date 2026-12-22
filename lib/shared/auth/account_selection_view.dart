import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/constants/app_assets.dart';
import '../../app/routes/app_pages.dart';
import '../../app/themes/app_colors.dart';
import '../../employer/routes/app_routes.dart';
import 'brand_wordmark.dart';

class AccountSelectionView extends StatelessWidget {
  const AccountSelectionView({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final hPad = (size.width * 0.06).clamp(20.0, 28.0);
    final cardHeight = (size.height * 0.255).clamp(172.0, 214.0);

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.fromLTRB(hPad, padding.top + 10, hPad, 0),
        child: Column(
          children: [
            const BrandWordmark(),
            SizedBox(height: size.height * 0.03),
            Text(
              'role_question'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: (size.width * 0.055).clamp(18.0, 22.0),
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: size.height * 0.022),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _RoleCard(
                    height: cardHeight,
                    background: const Color(0xFFFFF3D4),
                    accent: AppColors.orange,
                    image: AppAssets.roleJobSeeker,
                    title: 'role_seeker_title'.tr,
                    subtitle: 'role_seeker_subtitle'.tr,
                    onTap: () => Get.toNamed(Routes.seekerIntro),
                  ),
                  const SizedBox(height: 16),
                  _RoleCard(
                    height: cardHeight,
                    background: const Color(0xFFE4F6E6),
                    accent: const Color(0xFF2E9B5C),
                    image: AppAssets.roleEmployer,
                    title: 'role_employer_title'.tr,
                    subtitle: 'role_employer_subtitle'.tr,
                    onTap: () => Get.toNamed(AppRoutes.employerIntro),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(8, 12, 8, 20 + padding.bottom),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'already_account'.tr,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textGray,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.toNamed(Routes.login),
                    child: Text(
                      'login_link'.tr,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final double height;
  final Color background;
  final Color accent;
  final String image;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.height,
    required this.background,
    required this.accent,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 45,
                child: Image.asset(
                  image,
                  fit: BoxFit.cover,
                  alignment: const Alignment(-0.15, 0.2),
                  filterQuality: FilterQuality.high,
                ),
              ),
              Expanded(
                flex: 55,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textGray,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 22,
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
      ),
    );
  }
}
