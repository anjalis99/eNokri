import 'package:flutter/material.dart';

import '../themes/app_colors.dart';
import 'app_button.dart';

/// Seeker-side empty state with optional title and CTA.
class EmptyStateView extends StatelessWidget {
  final String message;
  final String? title;
  final IconData icon;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;
  final Color accent;

  const EmptyStateView({
    super.key,
    required this.message,
    this.title,
    this.icon = Icons.inbox_outlined,
    this.buttonLabel,
    this.onButtonPressed,
    this.accent = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: accent.withAlpha(26),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: accent),
            ),
            const SizedBox(height: 20),
            if (title != null && title!.trim().isNotEmpty) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textGray,
                height: 1.4,
              ),
            ),
            if (buttonLabel != null &&
                buttonLabel!.trim().isNotEmpty &&
                onButtonPressed != null) ...[
              const SizedBox(height: 24),
              AppButton(
                text: buttonLabel!,
                width: 220,
                onPressed: onButtonPressed,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
