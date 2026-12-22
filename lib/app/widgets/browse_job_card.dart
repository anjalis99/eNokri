import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/home_controller.dart';
import '../controllers/my_jobs_controller.dart';
import '../../shared/card_status_row.dart';
import '../data/job_model.dart';
import '../routes/app_pages.dart';
import '../themes/app_colors.dart';
import '../utils/app_utils.dart';
import '../utils/application_status_utils.dart';
import 'job_logo.dart';
import 'job_status_badge.dart';

/// Browse/list job card: orange left accent, chip, date, 2x2 meta.
class BrowseJobCard extends StatelessWidget {
  final JobModel job;
  final VoidCallback? onTap;
  /// Rendered above the logo/title row (e.g. recommendation reason chip).
  final Widget? topBadge;
  /// Shows `job.categoryPath` ("Category > Subcategory") under the title.
  final bool showCategoryPath;
  final int? titleMaxLines;

  const BrowseJobCard({
    super.key,
    required this.job,
    this.onTap,
    this.topBadge,
    this.showCategoryPath = false,
    this.titleMaxLines,
  });

  @override
  Widget build(BuildContext context) {
    final home = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : null;
    final myJobs = Get.isRegistered<MyJobsController>()
        ? Get.find<MyJobsController>()
        : null;

    Widget buildCard() {
      final isUnread = home?.isJobUnseen(job.id) ?? false;
      var status = job.applicationStatus;
      var statusLabel = job.applicationStatusLabel;
      if (myJobs != null) {
        for (final app in myJobs.applications) {
          if (app.jobId == job.id || app.job.id == job.id) {
            if (ApplicationStatusUtils.isUserApplicationStatus(app.status)) {
              status = app.status;
              statusLabel = app.statusLabel;
            }
            break;
          }
        }
      }
      final normalizedStatus = ApplicationStatusUtils.normalize(status);
      final showHiringStatus =
          normalizedStatus == 'shortlisted' || normalizedStatus == 'hired';
      final alreadyApplied =
          ApplicationStatusUtils.isUserApplicationStatus(status);
      final isNew = !alreadyApplied && isUnread;
      const accent = AppColors.orange;
      final barColor = isNew ? const Color(0xFFE53935) : accent;

      return GestureDetector(
        onTap: () {
          AppUtils.hideKeyboard();
          if (onTap != null) {
            onTap!();
          } else {
            Get.toNamed(Routes.jobDetail, arguments: job);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: isNew
                ? Border.all(color: const Color(0xFFFFCDD2), width: 1)
                : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5, color: barColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (topBadge != null) ...[
                          topBadge!,
                          const SizedBox(height: 10),
                        ],
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _CompanyLogo(url: job.companyLogo, size: 54),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CardStatusRow(
                                    content: Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        if (isNew) const _NewBadge(),
                                        if (job.categoryLabel.isNotEmpty)
                                          _CategoryChip(label: job.categoryLabel),
                                        if (showHiringStatus && job.date.isNotEmpty)
                                          _PostedDate(date: job.date),
                                      ],
                                    ),
                                    status: alreadyApplied || showHiringStatus
                                        ? JobStatusBadge(
                                            status: status,
                                            label: statusLabel,
                                          )
                                        : job.date.isNotEmpty
                                            ? _PostedDate(date: job.date)
                                            : null,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    job.title,
                                    maxLines: titleMaxLines,
                                    overflow: titleMaxLines == null
                                        ? null
                                        : TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1A2B4A),
                                      height: 1.2,
                                    ),
                                  ),
                                  if (showCategoryPath &&
                                      job.categoryPath.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      job.categoryPath,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textGray,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 3),
                                  Text(
                                    job.employer,
                                    maxLines: titleMaxLines == null ? null : 1,
                                    overflow: titleMaxLines == null
                                        ? null
                                        : TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textGray,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFEEEEEE),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MetaItem(
                                icon: Icons.location_on_outlined,
                                label: job.location,
                                color: AppColors.textGray,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetaItem(
                                icon: Icons.access_time_outlined,
                                label: job.jobType,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _MetaItem(
                                icon: Icons.work_outline_rounded,
                                label: job.experience,
                                color: AppColors.textGray,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _MetaItem(
                                icon: Icons.account_balance_wallet_outlined,
                                label: job.salaryRange,
                                color: AppColors.textGray,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return home == null && myJobs == null ? buildCard() : Obx(buildCard);
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'new_badge'.tr,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _PostedDate extends StatelessWidget {
  final String date;

  const _PostedDate({required this.date});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.calendar_today_outlined,
          size: 12,
          color: AppColors.textGray,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            date,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textGray,
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  const _CategoryChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0E6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppColors.orange,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? url;
  final double size;

  const _CompanyLogo({required this.url, this.size = 52});

  @override
  Widget build(BuildContext context) {
    if (url != null && url!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: url!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          memCacheWidth: (size * 2).round(),
          memCacheHeight: (size * 2).round(),
          fadeInDuration: Duration.zero,
          fadeOutDuration: Duration.zero,
          placeholder: (_, __) => JobLogo(size: size),
          errorWidget: (_, __, ___) => JobLogo(size: size),
        ),
      );
    }
    return JobLogo(size: size);
  }
}
