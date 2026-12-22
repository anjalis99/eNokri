import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_text_styles.dart';
import '../utils/helpers.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final String? customLabel;
  final IconData? icon;

  const StatusChip({super.key, required this.status, this.customLabel, this.icon});

  /// Solid badge style (Active / Inactive / Shortlisted / etc.): colored bg + white text.
  static bool usesSolidStyle(String status) {
    final key = status.toLowerCase().trim().replaceAll(' ', '_');
    return key == 'active' ||
        key == 'inactive' ||
        key == 'shortlisted' ||
        key == 'shortlist' ||
        key == 'hired' ||
        key == 'hire' ||
        key == 'rejected' ||
        key == 'interview' ||
        key == 'paused' ||
        key == 'under_review' ||
        key == 'closed' ||
        key == 'not_available';
  }

  @override
  Widget build(BuildContext context) {
    // Ensure chip label follows current app language.
    final _ = Localizations.localeOf(context).languageCode;
    final label = customLabel ?? Helpers.statusLabel(status);
    final solid = usesSolidStyle(status);
    final color = Helpers.statusColor(status);
    final bgColor = solid ? color : Helpers.statusBgColor(status);
    final textColor = solid ? Colors.white : color;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.sp, color: textColor),
            SizedBox(width: 4.w),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 10.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
