import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../repositories/profile_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_navigator.dart';
import '../../utils/candidate_availability.dart';
import '../../utils/candidate_bookmark_identity.dart';
import '../../utils/candidate_premium.dart';
import '../../utils/helpers.dart';
import '../../utils/scroll_helpers.dart';
import '../../localization/translation_keys.dart';
import '../../routes/app_routes.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/premium_chip_widget.dart';
import '../../widgets/status_chip_widget.dart';
import '../candidates/application_detail_controller.dart';

// ────────────────────────── Controller ────────────────────────────
class SavedCandidatesController extends BaseController {
  SavedCandidatesController({ProfileRepository? repository})
      : _repo = repository ?? ProfileRepository();

  final ProfileRepository _repo;
  final candidates = <Map<String, dynamic>>[].obs;
  final isLoadingMore = false.obs;
  final hasMore = false.obs;
  int _currentPage = 1;
  int _loadGeneration = 0;

  final scrollCtrl = ScrollController();

  @override
  void onInit() {
    super.onInit();
    loadCandidates();
    scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (!isClosed &&
        scrollCtrl.hasClients &&
        scrollCtrl.position.extentAfter <= 280) {
      loadMore();
    }
  }

  Future<void> loadCandidates() async {
    final generation = ++_loadGeneration;
    isLoadingMore.value = false;
    setLoading();
    try {
      final res = await _repo.getSavedCandidates(page: 1);
      if (isClosed || generation != _loadGeneration) return;
      if (!res.success || res.data == null) {
        setError(res.message);
        return;
      }
      candidates.clear();
      _acceptPage(res.data!, page: 1);
      setSuccess();
    } catch (e) {
      if (!isClosed && generation == _loadGeneration) handleException(e);
    }
  }

  Future<void> loadMore() async {
    if (isClosed || isLoading || isLoadingMore.value || !hasMore.value) return;
    final generation = _loadGeneration;
    final page = _currentPage + 1;
    isLoadingMore.value = true;
    try {
      final res = await _repo.getSavedCandidates(page: page);
      if (isClosed || generation != _loadGeneration) return;
      if (res.success && res.data != null) {
        _acceptPage(res.data!, page: page);
      }
    } catch (_) {
      // Keep existing rows and allow retry from the list footer.
    } finally {
      if (!isClosed && generation == _loadGeneration) {
        isLoadingMore.value = false;
      }
    }
  }

  void _acceptPage(Map<String, dynamic> data, {required int page}) {
    final pagination = <String, dynamic>{};
    Object? rows = data;
    for (var depth = 0; depth < 4 && rows is Map; depth++) {
      final wrapper = rows;
      pagination.addAll(Map<String, dynamic>.from(wrapper));
      final paging = wrapper['pagination'] ?? wrapper['meta'];
      if (paging is Map) pagination.addAll(Map<String, dynamic>.from(paging));
      rows = wrapper['items'] ??
          wrapper['candidates'] ??
          wrapper['saved_candidates'] ??
          wrapper['data'];
    }
    final incoming = rows is List
        ? rows.whereType<Map>().map((row) => _flatten(Map<String, dynamic>.from(row)))
        : const <Map<String, dynamic>>[];
    final knownIds = candidates.map(candidateBookmarkUserId).where(
      (id) => id.isNotEmpty,
    ).toSet();
    final added = incoming.where((row) {
      final id = candidateBookmarkUserId(row);
      return id.isEmpty || knownIds.add(id);
    }).toList();
    candidates.addAll(added);
    _currentPage = page;
    final lastPage = int.tryParse(
      (pagination['last_page'] ?? pagination['total_pages'] ?? '').toString(),
    );
    final more = (pagination['has_more'] ??
        pagination['has_next_page'])?.toString().toLowerCase();
    final nextPage = pagination['next_page_url'];
    final next = more == 'true' || more == '1' ||
        (more == null &&
            ((lastPage != null && page < lastPage) ||
                (nextPage is String && nextPage.isNotEmpty)));
    hasMore.value = next && added.isNotEmpty;
    if (hasMore.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
    }
  }

  Map<String, dynamic> _flatten(Map<String, dynamic> item) {
    Map<String, dynamic>? nested;
    for (final key in ['candidate', 'user', 'profile']) {
      final value = item[key];
      if (value is Map) {
        nested = Map<String, dynamic>.from(value);
        break;
      }
    }
    late final Map<String, dynamic> merged;
    if (nested == null) {
      merged = Map<String, dynamic>.from(item);
    } else {
      merged = {...nested, ...item};
    }
    final userId = candidateBookmarkUserId(item, savedProfile: true);
    if (userId.isNotEmpty) merged['user_id'] = userId;
    merged['is_saved'] = true;
    if (merged['full_name'] == null && merged['name'] != null) {
      merged['full_name'] = merged['name'];
    }
    return CandidateAvailability.stripContact(merged);
  }

  Future<void> openCandidateDetail(Map<String, dynamic> item) async {
    final data = _flatten(item);
    final jobId = (data['job_id'] ?? data['jobId'] ?? '').toString();
    final applicationId = (data['application_id'] ?? data['applicationId'] ?? '').toString();
    final userId = candidateBookmarkUserId(data);
    final selectedIndex = candidates.indexOf(item);
    var refreshOffset = false;
    if (userId.isEmpty &&
        (data['full_name'] ?? data['name'] ?? '').toString().trim().isEmpty) {
      showError(TKeys.somethingWentWrong.tr);
      return;
    }
    if (Get.isRegistered<ApplicationDetailController>()) {
      Get.delete<ApplicationDetailController>(force: true);
    }
    await Get.toNamed(
      AppRoutes.applicationDetail,
      arguments: {
        'jobId': jobId,
        'applicationId': applicationId,
        'userId': userId,
        'preview': data,
        'fromSaved': true,
        'onBookmarkChanged': (String changedUserId, bool saved) {
          if (isClosed || userId.isEmpty || changedUserId != userId) return;
          final index = candidates.indexWhere(
            (row) => candidateBookmarkUserId(row) == userId,
          );
          if (!saved && index >= 0) {
            refreshOffset |= hasMore.value || isLoadingMore.value;
            candidates.removeAt(index);
          } else if (saved && index < 0) {
            candidates.insert(selectedIndex.clamp(0, candidates.length), item);
          }
        },
      },
    );
    if (!isClosed && refreshOffset) await loadCandidates();
  }

  @override
  void onClose() {
    scrollCtrl.dispose();
    super.onClose();
  }
}

// ────────────────────────── Screen ────────────────────────────────
class SavedCandidatesScreen extends StatefulWidget {
  const SavedCandidatesScreen({super.key});

  @override
  State<SavedCandidatesScreen> createState() => _SavedCandidatesScreenState();
}

class _SavedCandidatesScreenState extends State<SavedCandidatesScreen> {
  late final SavedCandidatesController ctrl;

  @override
  void initState() {
    super.initState();
    Get.delete<SavedCandidatesController>(force: true);
    ctrl = Get.put(SavedCandidatesController());
  }

  @override
  void dispose() {
    Get.delete<SavedCandidatesController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.screenBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              size: 20.r, color: Colors.black87),
          onPressed: () => AppNavigator.back(),
        ),
        title: Text(TKeys.savedCandidates.tr, style: AppTextStyles.heading4),
        centerTitle: true,
      ),
      body: Obx(() {
        if (ctrl.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ctrl.isError && ctrl.candidates.isEmpty) {
          return AppErrorWidget(
            message: ctrl.errorMessage,
            onRetry: ctrl.loadCandidates,
          );
        }
        if (ctrl.candidates.isEmpty) {
          return _EmptyState();
        }
        final loadingMore = ctrl.isLoadingMore.value;
        return RefreshIndicator(
          onRefresh: ctrl.loadCandidates,
          color: AppColors.primary,
          child: ListView.builder(
            key: const PageStorageKey<String>('employer_saved_candidates'),
            controller: ctrl.scrollCtrl,
            physics: EmployerScroll.physics,
            cacheExtent: 700,
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            itemCount: ctrl.candidates.length + (ctrl.hasMore.value ? 1 : 0),
            itemBuilder: (_, i) {
              if (i == ctrl.candidates.length) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.h),
                  child: Center(
                    child: loadingMore
                        ? const CircularProgressIndicator()
                        : TextButton(
                            onPressed: ctrl.loadMore,
                            child: Text(TKeys.loadMore.tr),
                          ),
                  ),
                );
              }
              final item = ctrl.candidates[i];
              return _CandidateCard(
                item: item,
                onTap: () => ctrl.openCandidateDetail(item),
              );
            },
          ),
        );
      }),
    );
  }
}

// ─────────────────────── Candidate Card ───────────────────────────
class _CandidateCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;
  const _CandidateCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = item['full_name'] as String? ?? TKeys.unknown.tr;
    final photo = item['profile_photo'] as String?;
    final qualification = item['qualification'] as String? ??
        item['course_name'] as String?;
    final experienceLabel = Helpers.experienceLabel(
      item['experience_label'],
      years: item['experience_years'] ?? item['experience'],
    );
    final categories = (item['categories'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final skillTags = (item['skill_tags'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final allTags = [...categories, ...skillTags];
    final availabilityTag = CandidateAvailability.tag(item);
    final premiumBadge = CandidatePremium.badge(item);
    final resume = availabilityTag != null
        ? null
        : item['resume'] as Map<String, dynamic>?;

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12.r),
          child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                CircleAvatar(
                  radius: 26.r,
                  backgroundColor: const Color(0xFF1A2340),
                  backgroundImage: (photo != null && photo.isNotEmpty)
                      ? NetworkImage(photo)
                      : null,
                  child: (photo == null || photo.isEmpty)
                      ? Icon(Icons.person, size: 28.r, color: Colors.white)
                      : null,
                ),
                SizedBox(width: 12.w),

                // Name + info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimaryLight,
                        ),
                      ),
                      if (qualification != null &&
                          qualification.isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          qualification,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                      SizedBox(height: 2.h),
                      Text(
                        experienceLabel,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                      if (premiumBadge != null || availabilityTag != null) ...[
                        SizedBox(height: 6.h),
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 4.h,
                          children: [
                            if (premiumBadge != null)
                              PremiumChip(label: premiumBadge),
                            if (availabilityTag != null)
                              StatusChip(
                                status: 'not_available',
                                customLabel: availabilityTag,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Bookmark icon
                Icon(Icons.bookmark_rounded,
                    color: AppColors.primary, size: 22.r),
              ],
            ),

            // ── Skill tags ──
            if (allTags.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: allTags
                    .map((tag) => _TagChip(label: tag))
                    .toList(),
              ),
            ],

            // ── Resume card ──
            if (resume != null) ...[
              SizedBox(height: 10.h),
              _ResumeCard(resume: resume),
            ],
          ],
        ),
          ),
        ),
      ),
    );
  }
}

// ────────────────────────── Tag Chip ──────────────────────────────
class _TagChip extends StatelessWidget {
  final String label;
  const _TagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderLight),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textSecondaryLight,
          fontSize: 11.sp,
        ),
      ),
    );
  }
}

// ──────────────────────── Resume Card ─────────────────────────────
class _ResumeCard extends StatelessWidget {
  final Map<String, dynamic> resume;
  const _ResumeCard({required this.resume});

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr);
      const months = [
        'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
        'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
      ];
      return '${months[dt.month - 1]} ${dt.day}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileName = resume['name'] as String? ??
        resume['file_name'] as String? ??
        'Resume.pdf';
    final sizeLabel = resume['size_label'] as String? ??
        resume['size'] as String? ??
        '';
    final updatedAt = _formatDate(
        resume['updated_at'] as String? ?? resume['created_at'] as String?);
    final subtitle = [
      if (sizeLabel.isNotEmpty) sizeLabel,
      if (updatedAt.isNotEmpty)
        TKeys.updatedPrefix.trParams({'date': updatedAt}),
    ].join(' • ');

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FF),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        children: [
          // PDF icon
          Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              color: const Color(0xFF1A56DB),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Text(
                'PDF',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimaryLight,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondaryLight,
                      fontSize: 10.sp,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────── Empty state ──────────────────────────
class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bookmark_border_rounded,
              size: 64.r, color: Colors.grey.shade300),
          SizedBox(height: 16.h),
          Text(
            TKeys.noSavedCandidatesYet.tr,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondaryLight,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            TKeys.savedCandidatesEmptySubtitle.tr,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textHintLight,
            ),
          ),
        ],
      ),
    );
  }
}
