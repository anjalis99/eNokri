import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'common_button.dart';
import 'common_loader.dart';

class RecruitmentContent extends StatelessWidget {
  final Widget child;

  const RecruitmentContent({super.key, required this.child});

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.homeContentWidth),
        child: child,
      ),
    ),
  );
}

class RecruitmentCard extends StatelessWidget {
  final Widget child;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const RecruitmentCard({
    super.key,
    required this.child,
    this.borderColor = AppColors.borderLight,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Material(
      color: Theme.of(context).cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        side: BorderSide(color: borderColor),
      ),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

class RecruitmentAvatar extends StatelessWidget {
  final String? photo;
  final String? initials;
  final double size;

  const RecruitmentAvatar({
    super.key,
    this.photo,
    this.initials,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: initials == null
          ? Icon(
              Icons.person_outline_rounded,
              size: size * 0.52,
              color: AppColors.secondary,
            )
          : FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                initials!,
                style: AppTextStyles.heading4.copyWith(
                  color: AppColors.secondary,
                ),
              ),
            ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.secondaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: photo == null || photo!.trim().isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: photo!,
                fit: BoxFit.cover,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class RecruitmentMeta extends StatelessWidget {
  final IconData icon;
  final String label;

  const RecruitmentMeta({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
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

class RecruitmentStagePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const RecruitmentStagePill({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: onTap != null,
      child: Material(
        color: selected
            ? AppColors.secondary.withValues(alpha: 0.14)
            : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? AppColors.secondaryLight : AppColors.borderLight,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: onTap == null ? 40 : AppSizes.touchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Align(
                alignment: Alignment.center,
                heightFactor: 1,
                widthFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: selected
                        ? AppColors.secondary
                        : AppColors.textPrimaryLight,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RecruitmentActions extends StatelessWidget {
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final bool busy;
  final bool footer;

  const RecruitmentActions({
    super.key,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.busy = false,
    this.footer = false,
  });

  @override
  Widget build(BuildContext context) {
    final buttons = [
      if (primaryLabel != null)
        AppButton(
          label: primaryLabel!,
          onPressed: onPrimary,
          isLoading: busy,
          backgroundColor: AppColors.primaryDark,
          height: AppSizes.touchTarget,
        ),
      if (secondaryLabel != null)
        AppButton(
          label: secondaryLabel!,
          onPressed: busy ? null : onSecondary,
          isOutlined: true,
          backgroundColor: busy || onSecondary == null
              ? AppColors.textSecondaryLight
              : AppColors.error,
          height: AppSizes.touchTarget,
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    final actions = LayoutBuilder(
      builder: (context, constraints) {
        if (buttons.length == 1) return buttons.single;
        final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
        if (constraints.maxWidth < (largeText ? 420 : 240)) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [buttons.first, const SizedBox(height: 8), buttons.last],
          );
        }
        return Row(
          children: [
            Expanded(child: buttons.first),
            const SizedBox(width: 10),
            Expanded(child: buttons.last),
          ],
        );
      },
    );

    return footer
        ? DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.cardLight,
              border: Border(top: BorderSide(color: AppColors.borderLight)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.homeGutter,
                vertical: 10,
              ),
              child: actions,
            ),
          )
        : actions;
  }
}

class RecruitmentResumePreview extends StatelessWidget {
  final Map<String, dynamic> resume;

  const RecruitmentResumePreview({super.key, required this.resume});

  @override
  Widget build(BuildContext context) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final filename =
        resume['name'] as String? ??
        resume['file_name'] as String? ??
        'Resume.pdf';
    final size =
        resume['size_label'] as String? ?? resume['size'] as String? ?? '';
    final updatedAt = DateTime.tryParse(
      (resume['updated_at'] ?? resume['created_at'] ?? '').toString(),
    );
    final subtitle = [
      if (size.isNotEmpty) size,
      if (updatedAt != null)
        TKeys.updatedPrefix.trParams({
          'date': '${months[updatedAt.month - 1]} ${updatedAt.day}',
        }),
    ].join(' • ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(
              Icons.picture_as_pdf_outlined,
              size: 24,
              color: AppColors.secondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(filename, style: AppTextStyles.labelLarge),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RecruitmentResumeAction extends StatelessWidget {
  final String filename;
  final String subtitle;
  final VoidCallback open;
  final VoidCallback download;
  final bool downloading;

  const RecruitmentResumeAction({
    super.key,
    required this.filename,
    required this.subtitle,
    required this.open,
    required this.download,
    required this.downloading,
  });

  @override
  Widget build(BuildContext context) {
    return RecruitmentCard(
      onTap: open,
      child: Row(
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            size: 28,
            color: AppColors.error,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(filename, style: AppTextStyles.labelLarge),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: TKeys.downloadResume.tr,
            onPressed: downloading ? null : download,
            icon: downloading
                ? const SizedBox.square(
                    dimension: 20,
                    child: AppLoader(size: 20),
                  )
                : const Icon(
                    Icons.download_outlined,
                    size: 22,
                    color: AppColors.secondary,
                  ),
          ),
        ],
      ),
    );
  }
}
