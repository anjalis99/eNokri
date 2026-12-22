import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../shared/card_status_row.dart';
import '../data/job_request_model.dart';
import '../themes/app_colors.dart';
import 'job_request_status_chip.dart';

class JobRequestCard extends StatelessWidget {
  final JobRequestModel request;
  final String statusLabel;
  final VoidCallback? onTap;

  const JobRequestCard({
    super.key,
    required this.request,
    required this.statusLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final date = request.formattedSubmittedAt;
    final location = request.locationLabel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 7),
      child: Material(
        color: Colors.white,
        elevation: 1,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final title = Text(
                      request.categoryName.isNotEmpty
                          ? request.categoryName
                          : 'job_request'.tr,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                        height: 1.25,
                      ),
                    );
                    final badge = JobRequestStatusChip(
                      status: request.status,
                      label: request.statusLabel.isEmpty
                          ? statusLabel
                          : request.statusLabel,
                    );
                    final stackBadge = constraints.maxWidth < 249 ||
                        MediaQuery.textScalerOf(context).scale(13) > 17;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0xFFFDEEE4),
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          child: SizedBox.square(
                            dimension: 42,
                            child: Icon(
                              Icons.assignment_outlined,
                              color: Color(0xFFC2500F),
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: stackBadge
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    title,
                                    const SizedBox(height: 6),
                                    badge,
                                  ],
                                )
                              : CardStatusRow(
                                  content: title,
                                  status: badge,
                                  sizeStatusToContent: true,
                                ),
                        ),
                      ],
                    );
                  },
                ),
                if (location.isNotEmpty || date.isNotEmpty)
                  const SizedBox(height: 10),
                if (location.isNotEmpty)
                  _MetaRow(icon: Icons.location_on_outlined, text: location),
                if (location.isNotEmpty && date.isNotEmpty)
                  const SizedBox(height: 4),
                if (date.isNotEmpty)
                  _MetaRow(icon: Icons.schedule_outlined, text: date),
                if (request.description.isNotEmpty) ...[
                  const Divider(height: 18, color: AppColors.border),
                  Text(
                    request.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppColors.textDark),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textLabel),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textLabel,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}
