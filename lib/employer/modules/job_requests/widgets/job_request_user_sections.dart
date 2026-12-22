import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../localization/translation_keys.dart';
import '../../../models/user_requirement_model.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/candidate_availability.dart';
import '../../../utils/helpers.dart';
import '../job_request_detail_controller.dart';

String? _text(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

class JobRequestUserSections extends StatelessWidget {
  final Map<String, dynamic> data;
  final EmployerJobRequestDetailController ctrl;

  const JobRequestUserSections({
    super.key,
    required this.data,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ApplicationInfoSection(data: data),
        _SkillsSection(data: data),
        _PreferencesSection(data: data),
        _WorkExperienceSection(data: data),
        _QualificationsSection(data: data),
        if (!CandidateAvailability.isContactHidden(data))
          _ResumeSection(data: data, ctrl: ctrl),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _ApplicationInfoSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ApplicationInfoSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final qualification = _text(data['qualification']);
    final courseName = _text(data['course_name']);
    final experienceRaw = _text(data['experience_label']) ??
        _text(data['experience']) ??
        _text(data['total_experience']);
    final experience =
        experienceRaw == null ? null : Helpers.experienceLabel(experienceRaw);
    final bio = _text(data['bio']) ?? _text(data['about']);
    final applicationMessage = _text(data['application_message']) ??
        _text(data['message']);
    final appliedAt = _text(data['applied_at_display']) ??
        _text(data['application_date']) ??
        _text(data['request_date_display']);
    final address = _text(data['address']);

    final rows = <Widget>[];
    if (experience != null) {
      rows.add(_InfoTile(
        icon: Icons.work_history_outlined,
        label: TKeys.experience.tr,
        value: experience,
      ));
    }
    if (qualification != null || courseName != null) {
      rows.add(_InfoTile(
        icon: Icons.school_outlined,
        label: TKeys.qualification.tr,
        value: [
          if (qualification != null) qualification,
          if (courseName != null) courseName,
        ].join(' • '),
      ));
    }
    if (appliedAt != null) {
      rows.add(_InfoTile(
        icon: Icons.calendar_today_outlined,
        label: TKeys.jobRequestDate.tr,
        value: appliedAt,
      ));
    }
    if (address != null) {
      rows.add(_InfoTile(
        icon: Icons.home_outlined,
        label: TKeys.address.tr,
        value: address,
      ));
    }
    if (bio != null) {
      rows.add(_InfoTile(
        icon: Icons.person_outline_rounded,
        label: TKeys.bio.tr,
        value: bio,
      ));
    }
    if (applicationMessage != null) {
      rows.add(_InfoTile(
        icon: Icons.chat_bubble_outline_rounded,
        label: TKeys.applicationMessage.tr,
        value: applicationMessage,
      ));
    }

    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: TKeys.applicationDetails.tr),
          SizedBox(height: 10.h),
          _CardBox(child: Column(children: _withDividers(rows))),
        ],
      ),
    );
  }
}

class _SkillsSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _SkillsSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final skillTags = (data['skill_tags'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    final skills = (data['skills'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    final categories = (data['categories'] as List<dynamic>?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    final allTags = {...categories, ...skillTags, ...skills}.toList();
    if (allTags.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: TKeys.expertiseAndSkills.tr),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: allTags.map((tag) => _SkillChip(label: tag)).toList(),
          ),
        ],
      ),
    );
  }
}

class _PreferencesSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _PreferencesSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final prefs = <String>[];
    final raw = data['preferences'] ??
        data['job_preferences'] ??
        data['user_preferences'];

    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final label = item['label'] ?? item['name'];
          final value = item['value'] ?? item['preference'];
          if (label != null && value != null) {
            prefs.add(
              '${Helpers.fieldLabel(label.toString())}: ${Helpers.preferenceValue(value.toString())}',
            );
          } else {
            final text = _text(item['title'] ?? item['name']);
            if (text != null) prefs.add(Helpers.preferenceValue(text));
          }
        } else {
          final text = _text(item);
          if (text != null) prefs.add(Helpers.preferenceValue(text));
        }
      }
    } else if (raw is Map) {
      raw.forEach((key, value) {
        final text = _text(value);
        if (text != null) {
          prefs.add(
            '${Helpers.fieldLabel(key.toString())}: ${Helpers.preferenceValue(text)}',
          );
        }
      });
    }

    if (prefs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: TKeys.preferences.tr),
          SizedBox(height: 10.h),
          _CardBox(
            child: Column(
              children: prefs
                  .map(
                    (p) => _InfoTile(
                      icon: Icons.tune_rounded,
                      label: TKeys.preference.tr,
                      value: p,
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkExperienceSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _WorkExperienceSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final workExpRaw = data['work_experience'];
    final workExp = workExpRaw is Map<String, dynamic>
        ? workExpRaw
        : workExpRaw is Map
            ? Map<String, dynamic>.from(workExpRaw)
            : null;
    final items = (workExp?['items'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        [];
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            title: _text(workExp?['title']) ?? TKeys.workExperience.tr,
          ),
          SizedBox(height: 12.h),
          ...items.map((item) => _WorkExpItem(item: item)),
        ],
      ),
    );
  }
}

class _QualificationsSection extends StatelessWidget {
  final Map<String, dynamic> data;
  const _QualificationsSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final qualsRaw = data['qualifications'];
    final quals = qualsRaw is Map<String, dynamic>
        ? qualsRaw
        : qualsRaw is Map
            ? Map<String, dynamic>.from(qualsRaw)
            : null;
    final items = _uniqueQualItems(quals?['items'] as List<dynamic>? ?? const []);
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            title:
                _text(quals?['title']) ?? TKeys.requiredQualifications.tr,
          ),
          SizedBox(height: 10.h),
          ...items.map((item) => _QualItem(item: item)),
        ],
      ),
    );
  }
}

List<Map<String, dynamic>> _uniqueQualItems(List<dynamic> rawItems) {
  final seen = <String>{};
  final result = <Map<String, dynamic>>[];
  for (final raw in rawItems) {
    if (raw is! Map) continue;
    final item = Map<String, dynamic>.from(raw);
    final title = _text(item['title']);
    if (title == null) continue;
    if (!seen.add(title.toLowerCase())) continue;
    result.add(item);
  }
  return result;
}

class _ResumeSection extends StatelessWidget {
  final Map<String, dynamic> data;
  final EmployerJobRequestDetailController ctrl;
  const _ResumeSection({required this.data, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final resume = UserRequirementModel.resumeFromData(data);
    if (resume == null) return const SizedBox.shrink();

    final fileName = resume['file_name'] as String? ?? 'Resume.pdf';
    final sizeLabel = resume['file_size_label'] as String? ?? '';
    final updatedLabel = resume['updated_label'] as String?;
    final resumeUrl = _text(resume['file_url']) ??
        _text(resume['url']) ??
        _text(resume['download_url']) ??
        _text(resume['path']);

    Future<void> openResume() async {
      if (resumeUrl == null || resumeUrl.isEmpty) {
        ctrl.downloadResume();
        return;
      }
      final uri = Uri.tryParse(resumeUrl);
      if (uri == null) {
        ctrl.downloadResume();
        return;
      }
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) ctrl.downloadResume();
    }

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: TKeys.resume.tr),
          SizedBox(height: 10.h),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            child: InkWell(
              onTap: openResume,
              borderRadius: BorderRadius.circular(12.r),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44.r,
                      height: 44.r,
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Icon(
                        Icons.picture_as_pdf_rounded,
                        color: AppColors.error,
                        size: 24.sp,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fileName,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            [
                              if (sizeLabel.isNotEmpty) sizeLabel,
                              TKeys.pdfDocument.tr,
                              if (updatedLabel != null &&
                                  updatedLabel.isNotEmpty)
                                updatedLabel,
                            ].join(' • '),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.textHintLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: ctrl.downloadResume,
                      child: Obx(() {
                        if (ctrl.isDownloading.value) {
                          return SizedBox(
                            width: 36.r,
                            height: 36.r,
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        }
                        return Container(
                          width: 36.r,
                          height: 36.r,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            Icons.download_rounded,
                            color: AppColors.primary,
                            size: 20.sp,
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  final Widget child;
  const _CardBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }
}

List<Widget> _withDividers(List<Widget> rows) {
  final result = <Widget>[];
  for (var i = 0; i < rows.length; i++) {
    if (i > 0) {
      result.add(Divider(height: 16.h, color: AppColors.borderLight));
    }
    result.add(rows[i]);
  }
  return result;
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18.sp, color: AppColors.primary),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textHintLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                value,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimaryLight,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SkillChip extends StatelessWidget {
  final String label;
  const _SkillChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(20.r),
        color: AppColors.secondaryLight.withValues(alpha: 0.3),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.secondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _WorkExpItem extends StatelessWidget {
  final Map<String, dynamic> item;
  const _WorkExpItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final jobTitle = _text(item['job_title']);
    final company = _text(item['company_name']);
    final periodLabel =
        _text(item['period_label']) ?? _text(item['duration_label']);
    final responsibility = _text(item['responsibility']);
    if (jobTitle == null && company == null) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    jobTitle ?? company ?? '',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.secondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (periodLabel != null)
                  Text(
                    periodLabel,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textHintLight,
                    ),
                  ),
              ],
            ),
            if (company != null && jobTitle != null) ...[
              SizedBox(height: 4.h),
              Text(
                company,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (responsibility != null) ...[
              SizedBox(height: 6.h),
              Text(
                responsibility,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QualItem extends StatelessWidget {
  final Map<String, dynamic> item;
  const _QualItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final title = _text(item['title']);
    if (title == null) return const SizedBox.shrink();
    final subtitle = _text(item['subtitle']);
    final meta = _text(item['meta']);

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: _CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null) ...[
              SizedBox(height: 4.h),
              Text(
                subtitle,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
            if (meta != null) ...[
              SizedBox(height: 4.h),
              Text(
                meta,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textHintLight,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
