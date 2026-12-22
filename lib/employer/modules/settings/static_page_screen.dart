import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';

class StaticPageScreen extends StatelessWidget {
  const StaticPageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Per-route args: Get.arguments points at whichever route is on top.
    final raw = ModalRoute.of(context)?.settings.arguments;
    final args =
        raw is Map ? Map<String, dynamic>.from(raw) : const <String, dynamic>{};
    final title = args['title'] as String? ?? '';
    final content = args['content'] as String? ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: AppTextStyles.heading4),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18.sp,
          ),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
            boxShadow: AppColors.cardShadow,
          ),
          child: _HtmlContent(html: content, isDark: isDark),
        ),
      ),
    );
  }
}

// ─── HTML-to-widget renderer ─────────────────────────────────────────────────
// Supports: <h1> <h2> <h3> <h4> <p> <li> <br>  — all other tags are stripped.

class _HtmlContent extends StatelessWidget {
  final String html;
  final bool isDark;
  const _HtmlContent({required this.html, required this.isDark});

  Color get _textPrimary =>
      isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
  Color get _textSecondary =>
      isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
  Color get _divider =>
      isDark ? AppColors.borderDark : AppColors.borderLight;

  @override
  Widget build(BuildContext context) {
    if (html.isEmpty) {
      return Text(
        'No content available.',
        style: AppTextStyles.bodyMedium.copyWith(color: _textSecondary),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _parse(html),
    );
  }

  List<Widget> _parse(String html) {
    final widgets = <Widget>[];

    final blockPattern = RegExp(
      r'<(h[1-4]|p|li)[^>]*>([\s\S]*?)<\/\1>|<br\s*/?>',
      caseSensitive: false,
    );

    int cursor = 0;
    for (final match in blockPattern.allMatches(html)) {
      if (match.start > cursor) {
        final raw = _strip(html.substring(cursor, match.start));
        if (raw.isNotEmpty) {
          widgets.add(_para(raw));
          widgets.add(SizedBox(height: 8.h));
        }
      }

      final tag = match.group(1)?.toLowerCase();
      final inner = _strip(match.group(2) ?? '');

      if (tag == null) {
        widgets.add(SizedBox(height: 8.h));
      } else if (tag == 'h1' || tag == 'h2') {
        if (inner.isNotEmpty) {
          if (widgets.isNotEmpty) {
            widgets.add(Divider(height: 24.h, color: _divider));
          }
          widgets.add(Text(
            inner,
            style: AppTextStyles.heading3.copyWith(
              color: _textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ));
          widgets.add(SizedBox(height: 12.h));
        }
      } else if (tag == 'h3' || tag == 'h4') {
        if (inner.isNotEmpty) {
          widgets.add(Text(
            inner,
            style: AppTextStyles.labelLarge.copyWith(
              color: _textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ));
          widgets.add(SizedBox(height: 8.h));
        }
      } else if (tag == 'p') {
        if (inner.isNotEmpty) {
          widgets.add(_para(inner));
          widgets.add(SizedBox(height: 10.h));
        }
      } else if (tag == 'li') {
        if (inner.isNotEmpty) {
          widgets.add(Padding(
            padding: EdgeInsets.only(left: 4.w, bottom: 6.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 6.h, right: 8.w),
                  child: Container(
                    width: 5.w,
                    height: 5.w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Expanded(child: _para(inner)),
              ],
            ),
          ));
        }
      }

      cursor = match.end;
    }

    if (cursor < html.length) {
      final raw = _strip(html.substring(cursor));
      if (raw.isNotEmpty) widgets.add(_para(raw));
    }

    if (widgets.isEmpty) {
      final plain = _strip(html);
      if (plain.isNotEmpty) widgets.add(_para(plain));
    }

    return widgets;
  }

  Widget _para(String text) => Text(
        text,
        style: AppTextStyles.bodyMedium.copyWith(
          color: _textSecondary,
          height: 1.7,
        ),
      );

  String _strip(String input) =>
      input.replaceAll(RegExp(r'<[^>]*>'), '').trim();
}
