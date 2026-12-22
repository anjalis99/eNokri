import 'package:flutter/material.dart';

import '../../app/themes/app_colors.dart';

class FieldHelperText extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;

  const FieldHelperText({
    super.key,
    required this.text,
    this.padding = const EdgeInsets.only(top: 4, bottom: 8),
  });

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Text(
        text,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textGray,
          height: 1.35,
        ),
      ),
    );
  }
}
