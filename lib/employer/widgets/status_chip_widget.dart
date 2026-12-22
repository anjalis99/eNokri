import 'package:flutter/material.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import '../utils/helpers.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final String? customLabel;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.status,
    this.customLabel,
    this.icon,
  });

  /// Solid badge style for statuses such as Active, Inactive and Shortlisted.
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
    final textColor = solid
        ? (bgColor.computeLuminance() > 0.179 ? Colors.black : Colors.white)
        : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSizes.statusRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.statusBadge.copyWith(color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}
