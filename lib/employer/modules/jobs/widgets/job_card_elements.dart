import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/app_text_styles.dart';

class JobContentWidth extends StatelessWidget {
  final Widget child;

  const JobContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSizes.homeContentWidth),
      child: child,
    ),
  );
}

class JobCardSurface extends StatelessWidget {
  final Widget child;

  const JobCardSurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

class JobCardTag extends StatelessWidget {
  final String label;
  final Color? accent;

  const JobCardTag({super.key, required this.label, this.accent});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent?.withValues(alpha: 0.14) ?? AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppSizes.statusRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.statusBadge.copyWith(
            color: accent == null
                ? AppColors.textSecondaryLight
                : AppColors.textPrimaryLight,
            fontWeight: accent == null ? FontWeight.w500 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class JobCardMeta extends StatelessWidget {
  final IconData icon;
  final String label;

  const JobCardMeta({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondaryLight),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondaryLight,
            ),
          ),
        ),
      ],
    );
  }
}

class JobCardAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color accent;

  const JobCardAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accent = AppColors.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        foregroundColor: accent,
        backgroundColor: accent.withValues(alpha: 0.09),
        minimumSize: const Size.square(AppSizes.touchTarget),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}

class JobStatusControl extends StatelessWidget {
  final bool isActive;
  final String label;
  final VoidCallback onToggle;

  const JobStatusControl({
    super.key,
    required this.isActive,
    required this.label,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Switch(
        value: isActive,
        activeTrackColor: AppColors.success,
        inactiveTrackColor: AppColors.inactiveStatusBg,
        onChanged: (_) => onToggle(),
      ),
    );
  }
}
