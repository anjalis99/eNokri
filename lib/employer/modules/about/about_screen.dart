import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/language_controller.dart';
import '../../localization/translation_keys.dart';
import '../../models/employer_about_model.dart';
import '../../repositories/employer_features_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../utils/scroll_helpers.dart';
import '../../widgets/app_logo_widget.dart';
import '../dashboard/dashboard_controller.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  EmployerAboutModel? _localAbout;

  @override
  void initState() {
    super.initState();
    _ensureAboutLoaded();
  }

  Future<void> _ensureAboutLoaded() async {
    if (Get.isRegistered<DashboardController>()) {
      final dash = Get.find<DashboardController>();
      await dash.loadEmployerAbout();
      return;
    }
    try {
      final result = await EmployerFeaturesRepository().getEmployerAbout();
      if (!mounted) return;
      if (result.success && result.data != null) {
        setState(() => _localAbout = result.data);
      }
    } catch (_) {
      // Keep translation fallbacks.
    }
  }

  EmployerAboutModel? get _about {
    if (Get.isRegistered<DashboardController>()) {
      return Get.find<DashboardController>().employerAbout.value;
    }
    return _localAbout;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget bodyBuilder() {
      // Rebuild when language changes so HI/EN .tr copy never stays stale.
      if (Get.isRegistered<LanguageController>()) {
        final _ = LanguageController.to.locale.languageCode;
      }

      final about = _about;
      final title =
          (about?.title.isNotEmpty == true)
              ? about!.title
              : TKeys.aboutHeaderTitle.tr;
      final subtitle =
          (about?.subtitle.isNotEmpty == true)
              ? about!.subtitle
              : TKeys.aboutTagline.tr;
      final description =
          (about?.description.isNotEmpty == true)
              ? about!.description
              : TKeys.aboutUsBody.tr;
      final features = about?.features ?? const <EmployerFeatureItem>[];

      return ScrollConfiguration(
        behavior: const EmployerScrollBehavior(),
        child: SingleChildScrollView(
          physics: EmployerScroll.physics,
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderCard(isDark: isDark, title: title, subtitle: subtitle),
              SizedBox(height: 16.h),
              _FeatureCards(isDark: isDark, features: features),
              SizedBox(height: 16.h),
              _AboutSection(
                isDark: isDark,
                icon: Icons.info_outline_rounded,
                accent: AppColors.primary,
                title: TKeys.aboutUsTitle.tr,
                body: description,
              ),
              _AboutSection(
                isDark: isDark,
                icon: Icons.flag_outlined,
                accent: AppColors.secondary,
                title: TKeys.ourMissionTitle.tr,
                body: TKeys.ourMissionBody.tr,
              ),
              _AboutSection(
                isDark: isDark,
                icon: Icons.star_outline_rounded,
                accent: const Color(0xFFE6A817),
                title: TKeys.whyChooseUsTitle.tr,
                body: TKeys.whyChooseUsBody.tr,
              ),
              _AboutSection(
                isDark: isDark,
                icon: Icons.checklist_rounded,
                accent: const Color(0xFF5B6EF5),
                title: TKeys.whatYouCanDoTitle.tr,
                body: TKeys.whatYouCanDoBody.tr,
              ),
              _AboutSection(
                isDark: isDark,
                icon: Icons.verified_user_outlined,
                accent: AppColors.activeStatus,
                title: TKeys.ourCommitmentTitle.tr,
                body: TKeys.ourCommitmentBody.tr,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          TKeys.aboutUs.tr,
          softWrap: true,
          style: AppTextStyles.heading4.copyWith(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18.sp,
            color:
                isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body:
          Get.isRegistered<DashboardController>()
              ? Obx(bodyBuilder)
              : Get.isRegistered<LanguageController>()
              ? Obx(bodyBuilder)
              : bodyBuilder(),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final bool isDark;
  final String title;
  final String subtitle;
  const _HeaderCard({
    required this.isDark,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: AppColors.cardShadowSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AppLogoSmall(width: 170),
          SizedBox(height: 16.h),
          Text(
            title,
            textAlign: TextAlign.center,
            softWrap: true,
            style: AppTextStyles.heading3.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.35,
              color:
                  isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
            ),
          ),
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              subtitle,
              textAlign: TextAlign.center,
              softWrap: true,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCards extends StatelessWidget {
  final bool isDark;
  final List<EmployerFeatureItem> features;
  const _FeatureCards({required this.isDark, required this.features});

  @override
  Widget build(BuildContext context) {
    final items =
        features.isNotEmpty
            ? features
                .map(
                  (f) => _Feature(
                    icon: f.materialIcon,
                    imageUrl: f.hasImage ? f.image : null,
                    color: f.color,
                    title: f.title,
                    desc: f.description,
                  ),
                )
                .toList()
            : <_Feature>[
              _Feature(
                icon: Icons.verified_outlined,
                color: AppColors.primary,
                title: TKeys.featureVerifiedTitle.tr,
                desc: TKeys.featureVerifiedDesc.tr,
              ),
              _Feature(
                icon: Icons.people_alt_outlined,
                color: AppColors.secondary,
                title: TKeys.featureManageTitle.tr,
                desc: TKeys.featureManageDesc.tr,
              ),
              _Feature(
                icon: Icons.shield_outlined,
                color: AppColors.activeStatus,
                title: TKeys.featureSecureTitle.tr,
                desc: TKeys.featureSecureDesc.tr,
              ),
            ];

    // Always stack vertically — 3-column grid clips Hindi/English on many phones.
    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: 12.h),
          _FeatureCard(isDark: isDark, feature: items[i]),
        ],
      ],
    );
  }
}

class _Feature {
  final IconData icon;
  final String? imageUrl;
  final Color color;
  final String title;
  final String desc;
  _Feature({
    required this.icon,
    this.imageUrl,
    required this.color,
    required this.title,
    required this.desc,
  });
}

class _FeatureCard extends StatelessWidget {
  final bool isDark;
  final _Feature feature;
  const _FeatureCard({required this.isDark, required this.feature});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 16.h),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: AppColors.cardShadowSoft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: feature.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14.r),
            ),
            clipBehavior: Clip.antiAlias,
            child:
                feature.imageUrl != null
                    ? CachedNetworkImage(
                      imageUrl: feature.imageUrl!,
                      fit: BoxFit.cover,
                      errorWidget:
                          (_, __, ___) => Icon(
                            feature.icon,
                            size: 22.sp,
                            color: feature.color,
                          ),
                    )
                    : Icon(feature.icon, size: 22.sp, color: feature.color),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  feature.title,
                  softWrap: true,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color:
                        isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  feature.desc,
                  softWrap: true,
                  style: AppTextStyles.labelSmall.copyWith(
                    color:
                        isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  const _AboutSection({
    required this.isDark,
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: AppColors.cardShadowSoft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, size: 21.sp, color: accent),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Text(
                  title,
                  softWrap: true,
                  style: AppTextStyles.heading4.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                    color:
                        isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            body,
            softWrap: true,
            style: AppTextStyles.bodyMedium.copyWith(
              color:
                  isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}
