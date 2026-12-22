import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../themes/app_colors.dart';

class ApplicationRejectionReason extends StatelessWidget {
  const ApplicationRejectionReason({super.key, required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'rejection_reason'.tr,
          style: const TextStyle(
            color: AppColors.danger,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          reason,
          style: const TextStyle(
            color: AppColors.textDark,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
