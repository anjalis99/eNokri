import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/job_model.dart';
import '../routes/app_pages.dart';
import '../themes/app_colors.dart';
import 'job_logo.dart';

class JobCard extends StatelessWidget {
  final JobModel job;

  const JobCard({required this.job, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.toNamed(Routes.jobDetail, arguments: job),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEEEEE)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Status badge + date
              Row(
                children: [
                  _StatusBadge(status: job.status),
                  const Spacer(),
                  Text(
                    job.date,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Row 2: Logo + title + employer
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const JobLogo(size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          job.employer,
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
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: AppColors.textGray,
                  ),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      job.location,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGray,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Icon(
                    Icons.access_time_outlined,
                    size: 14,
                    color: AppColors.textGray,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    job.jobType,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              // Row 4: experience + salary
              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 14,
                    color: AppColors.textGray,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    job.experience,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 14,
                    color: AppColors.textGray,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    job.salaryRange,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final isShortlisted = status == 'SHORTLISTED';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isShortlisted
            ? const Color(0xFFD1E9FF)
            : const Color(0xFFEFF2F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isShortlisted ? AppColors.primary : AppColors.textGray,
        ),
      ),
    );
  }
}
