import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/info_page_controller.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../widgets/app_logo.dart';

class LegalContentView extends GetView<InfoPageController> {
  const LegalContentView({super.key});

  @override
  Widget build(BuildContext context) {
    // Per-route args: Get.arguments points at whichever route is on top.
    final raw = ModalRoute.of(context)?.settings.arguments;
    final args =
        raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
    final type = args['type'] as String? ?? 'privacy_policy';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAbout = type == 'about_us';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.darkSurface
            : AppColors.screenBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: isDark ? AppColors.darkOnSurface : AppColors.textDark,
          ),
          onPressed: AppUtils.safeBack,
        ),
        title: Text(
          _defaultTitle(type),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkOnSurface : AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        // Production About UI — independent of API HTML content.
        if (isAbout) {
          return const _AboutUsBody();
        }

        if (controller.errorMessage.value.isNotEmpty &&
            !controller.dataLoaded.value) {
          return _ErrorWidget(
            message: controller.errorMessage.value,
            onRetry: controller.fetchSettings,
            isDark: isDark,
          );
        }

        final data = controller.getLegalContent(type);
        final content = data['content']?.toString() ?? '';

        if (content.isEmpty) {
          return Center(
            child: Text(
              'error_loading_content'.tr,
              style: TextStyle(
                color: isDark ? AppColors.darkOnSurface : AppColors.textGray,
              ),
            ),
          );
        }

        final segments = _parseHtml(content);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...segments.map((seg) {
                if (seg.isHeading) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10, top: 8),
                    child: Text(
                      seg.text,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.darkOnSurface
                            : AppColors.textDark,
                      ),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    seg.text,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.7,
                      color: isDark
                          ? AppColors.darkOnSurface.withValues(alpha: 0.75)
                          : AppColors.textLabel,
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      }),
    );
  }

  String _defaultTitle(String type) {
    switch (type) {
      case 'privacy_policy':
        return 'privacy_policy_menu'.tr;
      case 'terms_and_conditions':
        return 'terms_conditions_menu'.tr;
      case 'about_us':
        return 'about_us_menu'.tr;
      default:
        return '';
    }
  }

  List<_HtmlSegment> _parseHtml(String html) {
    final segments = <_HtmlSegment>[];
    final pattern = RegExp(
      r'<(h[1-6]|p)[^>]*>(.*?)<\/\1>',
      dotAll: true,
      caseSensitive: false,
    );
    for (final match in pattern.allMatches(html)) {
      final tag = (match.group(1) ?? '').toLowerCase();
      final raw = match.group(2) ?? '';
      final text = _stripTags(raw).trim();
      if (text.isNotEmpty) {
        segments.add(_HtmlSegment(isHeading: tag.startsWith('h'), text: text));
      }
    }
    return segments;
  }

  String _stripTags(String html) => html
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
}

class _AboutUsBody extends StatelessWidget {
  const _AboutUsBody();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - value)),
            child: child,
          ),
        );
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFF0E8), Color(0xFFEBF3FF)],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const AppLogo(height: 72, width: 128, centered: true),
                  const SizedBox(height: 16),
                  Text(
                    'about_oho_title'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      letterSpacing: -0.3,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: 44,
                    height: 3.5,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      gradient: const LinearGradient(
                        colors: [AppColors.orange, AppColors.primary],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'about_oho_body'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      height: 1.55,
                      color: Color(0xFF4A4A4A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _AboutInfoCard(
              icon: Icons.info_outline_rounded,
              iconColor: AppColors.primary,
              title: 'about_the_app_title'.tr,
              body: 'about_the_app_body'.tr,
            ),
            const SizedBox(height: 12),
            _AboutInfoCard(
              icon: Icons.flag_rounded,
              iconColor: AppColors.orange,
              title: 'our_mission_title'.tr,
              body: 'our_mission_body'.tr,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 4,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'why_choose_us_title'.tr,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _WhyChooseTile(
              icon: Icons.touch_app_rounded,
              color: AppColors.primary,
              title: 'why_choose_easy'.tr,
              subtitle: 'why_choose_easy_desc'.tr,
            ),
            _WhyChooseTile(
              icon: Icons.bolt_rounded,
              color: AppColors.orange,
              title: 'why_choose_fast'.tr,
              subtitle: 'why_choose_fast_desc'.tr,
            ),
            _WhyChooseTile(
              icon: Icons.verified_rounded,
              color: const Color(0xFF2E9B5C),
              title: 'why_choose_reliable'.tr,
              subtitle: 'why_choose_reliable_desc'.tr,
            ),
            _WhyChooseTile(
              icon: Icons.travel_explore_rounded,
              color: const Color(0xFF2456AE),
              title: 'why_choose_smart'.tr,
              subtitle: 'why_choose_smart_desc'.tr,
            ),
            _WhyChooseTile(
              icon: Icons.dashboard_customize_rounded,
              color: const Color(0xFF7B2D8E),
              title: 'why_choose_organized'.tr,
              subtitle: 'why_choose_organized_desc'.tr,
            ),
            _WhyChooseTile(
              icon: Icons.shield_rounded,
              color: const Color(0xFF00897B),
              title: 'why_choose_secure'.tr,
              subtitle: 'why_choose_secure_desc'.tr,
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutInfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;

  const _AboutInfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: iconColor.withValues(alpha: 0.12)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0E000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: iconColor,
                    letterSpacing: -0.15,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 28,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.6,
                    color: Color(0xFF4A4A4A),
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

class _WhyChooseTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _WhyChooseTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.1)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                    color: Color(0xFF555555),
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

class _HtmlSegment {
  final bool isHeading;
  final String text;
  const _HtmlSegment({required this.isHeading, required this.text});
}

class _ErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final bool isDark;

  const _ErrorWidget({
    required this.message,
    required this.onRetry,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 52,
              color: isDark
                  ? AppColors.darkOnSurface.withValues(alpha: 0.3)
                  : AppColors.textGray.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: isDark ? AppColors.darkOnSurface : AppColors.textGray,
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              child: Text(
                'retry'.tr,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
