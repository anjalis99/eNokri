import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../themes/app_colors.dart';

/// Compact brand mark when a job has no company logo.
class JobLogo extends StatelessWidget {
  final double size;

  const JobLogo({this.size = 52, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7F0),
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: const Color(0xFFFFE0CC)),
      ),
      child: Image.asset(
        AppAssets.logoMark,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        isAntiAlias: true,
      ),
    );
  }
}

/// Pill badge used in job detail header.
class StatusBadgeLarge extends StatelessWidget {
  final String status;
  const StatusBadgeLarge({required this.status, super.key});

  @override
  Widget build(BuildContext context) {
    final isShortlisted = status == 'SHORTLISTED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: isShortlisted ? const Color(0xFFD1E9FF) : const Color(0xFFEFF2F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isShortlisted ? AppColors.primary : AppColors.textGray,
        ),
      ),
    );
  }
}
