import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../themes/app_colors.dart';
import '../utils/application_status_utils.dart';

/// Shared highlighted status badge for My Jobs (Nearby + Job Requests).
class JobStatusBadge extends StatelessWidget {
  final String status;
  final String? label;

  const JobStatusBadge({
    super.key,
    required this.status,
    this.label,
  });

  String get _normalized => ApplicationStatusUtils.normalize(status);

  static String displayLabelFor(String status, {String? label}) {
    final normalized = ApplicationStatusUtils.normalize(status);
    final alias = label?.trim().toLowerCase();
    if (normalized == 'active' && alias == 'pending') return 'status_pending'.tr;
    if (normalized == 'hired' && alias == 'selected') return 'status_selected'.tr;
    switch (normalized) {
      case 'applied':
        return 'status_applied'.tr;
      case 'shortlisted':
        return 'status_shortlisted'.tr;
      case 'rejected':
        return 'status_rejected'.tr;
      case 'hired':
        return 'status_hired'.tr;
      case 'reviewed':
        return 'status_reviewed'.tr;
      case 'active':
      case 'pending':
      case 'open':
        return 'status_active'.tr;
      case 'cancelled':
      case 'canceled':
        return 'status_cancelled'.tr;
      case 'fulfilled':
      case 'completed':
      case 'closed':
        return 'status_fulfilled'.tr;
    }
    final fromApi = label?.trim() ?? '';
    if (fromApi.isNotEmpty) return fromApi;
    if (normalized.isEmpty) return '—';
    return status.replaceAll('_', ' ');
  }

  Color get _accent {
    if (_normalized == 'active' && label?.trim().toLowerCase() == 'pending') {
      return AppColors.premiumGoldDark;
    }
    switch (_normalized) {
      // Application statuses
      case 'applied':
        return AppColors.primary;
      case 'shortlisted':
        return const Color(0xFF6544AB);
      case 'rejected':
        return AppColors.danger;
      case 'hired':
        return const Color(0xFF086654);
      case 'reviewed':
        return const Color(0xFFE68A00);
      // Job request statuses
      case 'active':
      case 'pending':
      case 'open':
        return const Color(0xFF2E7D32);
      case 'cancelled':
      case 'canceled':
        return AppColors.danger;
      case 'fulfilled':
      case 'completed':
      case 'closed':
        return AppColors.primary;
      default:
        return AppColors.textGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _accent;
    final icon = switch (_normalized) {
      'shortlisted' => Icons.bookmark_outline_rounded,
      'hired' => Icons.verified_outlined,
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                displayLabelFor(status, label: label),
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                  letterSpacing: 0.2,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
