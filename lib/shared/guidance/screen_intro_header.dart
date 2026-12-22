import 'package:flutter/material.dart';

import '../../app/themes/app_colors.dart';

class ScreenIntroHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final TextAlign textAlign;
  final EdgeInsetsGeometry padding;

  const ScreenIntroHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.textAlign = TextAlign.start,
    this.padding = const EdgeInsets.fromLTRB(0, 0, 0, 16),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: textAlign == TextAlign.center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          if (title.trim().isNotEmpty)
            Text(
              title,
              textAlign: textAlign,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
                height: 1.25,
              ),
            ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            if (title.trim().isNotEmpty) const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: textAlign,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
