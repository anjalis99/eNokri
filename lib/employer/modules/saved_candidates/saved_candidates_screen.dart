import 'package:flutter/material.dart';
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
import '../../widgets/common_loader.dart';
import '../../widgets/employer_form_layout.dart';
import '../../widgets/recruitment_components.dart';
import '../jobs/widgets/job_card_elements.dart';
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
      appBar: employerFormAppBar(
        context,
        TKeys.savedCandidates.tr,
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: RecruitmentContent(
        child: Obx(() {
          if (ctrl.isLoading) {
            return const AppLoader();
          }
          if (ctrl.isError && ctrl.candidates.isEmpty) {
            return AppErrorWidget(
              message: ctrl.errorMessage,
              onRetry: ctrl.loadCandidates,
            );
          }
          if (ctrl.candidates.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.bookmark_border_rounded,
              title: TKeys.noSavedCandidatesYet.tr,
              message: TKeys.savedCandidatesEmptySubtitle.tr,
            );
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: ctrl.candidates.length + (ctrl.hasMore.value ? 1 : 0),
              itemBuilder: (_, i) {
                if (i == ctrl.candidates.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: loadingMore
                          ? const AppLoader()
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
      ),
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
    final qualification =
        item['qualification'] as String? ?? item['course_name'] as String?;
    final experienceLabel = Helpers.experienceLabel(
      item['experience_label'],
      years: item['experience_years'] ?? item['experience'],
    );
    final categories =
        (item['categories'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final skillTags =
        (item['skill_tags'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final allTags = [...categories, ...skillTags];
    final availabilityTag = CandidateAvailability.tag(item);
    final premiumBadge = CandidatePremium.badge(item);
    final resume = availabilityTag != null
        ? null
        : item['resume'] as Map<String, dynamic>?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: RecruitmentCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RecruitmentAvatar(
                  photo: photo,
                  initials: Helpers.initialsFromName(name),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTextStyles.cardTitle),
                      if (qualification != null &&
                          qualification.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          qualification,
                          style: AppTextStyles.cardSubtitle.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.bookmark_rounded,
                  color: AppColors.secondary,
                  semanticLabel: TKeys.savedCandidates.tr,
                ),
              ],
            ),
            if (experienceLabel.isNotEmpty) ...[
              const SizedBox(height: 8),
              RecruitmentMeta(
                icon: Icons.work_outline_rounded,
                label: experienceLabel,
              ),
            ],
            if (premiumBadge != null || availabilityTag != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (premiumBadge != null) PremiumChip(label: premiumBadge),
                  if (availabilityTag != null)
                    StatusChip(
                      status: 'not_available',
                      customLabel: availabilityTag,
                    ),
                ],
              ),
            ],
            if (allTags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final tag in allTags) JobCardTag(label: tag)],
              ),
            ],
            if (resume != null) ...[
              const SizedBox(height: 10),
              RecruitmentResumePreview(resume: resume),
            ],
          ],
        ),
      ),
    );
  }
}
