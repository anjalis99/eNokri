import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../repositories/job_repository.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';

/// Bottom sheet for picking a job category before creating a job.
/// Loads categories from API. Shows first 6 tiles + "View All" if more exist.
class CreateJobCategorySheet extends StatefulWidget {
  const CreateJobCategorySheet({super.key});

  static void show() {
    Get.bottomSheet(
      const CreateJobCategorySheet(),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<CreateJobCategorySheet> createState() =>
      _CreateJobCategorySheetState();
}

class _CreateJobCategorySheetState extends State<CreateJobCategorySheet> {
  final _repo = JobRepository();
  List<Map<String, dynamic>> _categories = JobRepository.cachedCategories;
  bool _loading = !JobRepository.hasCachedCategories;
  String? _error;
  bool _refreshing = false;

  static const int _previewCount = 6;

  @override
  void initState() {
    super.initState();
    _loadCategories(forceRefresh: !JobRepository.hasCachedCategories);
  }

  bool _sameCategoryIds(
    List<Map<String, dynamic>> current,
    List<Map<String, dynamic>> next,
  ) {
    if (current.length != next.length) return false;
    for (var i = 0; i < current.length; i++) {
      if (current[i]['id']?.toString() != next[i]['id']?.toString()) {
        return false;
      }
    }
    return true;
  }

  Future<void> _loadCategories({bool forceRefresh = false}) async {
    // Cache hit → show immediately, soft-refresh in background.
    if (!forceRefresh && JobRepository.hasCachedCategories) {
      if (mounted) {
        setState(() {
          _categories = JobRepository.cachedCategories;
          _loading = false;
          _error = null;
          _refreshing = false;
        });
      }
      try {
        final cats = await _repo.getCategories();
        if (mounted && !_sameCategoryIds(_categories, cats)) {
          setState(() {
            _categories = cats;
            _refreshing = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _refreshing = false);
      }
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final cats = await _repo.getCategories(forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _categories = cats;
          _loading = false;
          _refreshing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasMore = _categories.length > _previewCount;
    final List<Map<String, dynamic>> displayed =
        hasMore ? _categories.take(_previewCount).toList() : _categories;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            // Title row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  TKeys.createByCategories.tr,
                  style: AppTextStyles.heading4
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    width: 30.w,
                    height: 30.w,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded,
                        size: 18.sp,
                        color: AppColors.textSecondaryLight),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
            if (_refreshing)
              Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: LinearProgressIndicator(
                  minHeight: 2.h,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                ),
              ),

            // Body: loading / error / grid
            if (_loading)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 32.h),
                child: Center(
                  child: CircularProgressIndicator(
                      color: AppColors.primary, strokeWidth: 2),
                ),
              )
            else if (_error != null)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24.h),
                child: Column(
                  children: [
                    Icon(Icons.error_outline_rounded,
                        color: AppColors.error, size: 32.sp),
                    SizedBox(height: 8.h),
                    Text(
                      TKeys.failedToLoadCategories.tr,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.textSecondaryLight),
                    ),
                    SizedBox(height: 12.h),
                    GestureDetector(
                      onTap: () => _loadCategories(forceRefresh: true),
                      child: Text(
                        TKeys.retry.tr,
                        style: AppTextStyles.labelMedium
                            .copyWith(color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayed.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 14.h,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (_, i) => _CategoryTile(
                  category: displayed[i],
                  onTap: () => _onCategoryTap(displayed[i]),
                ),
              ),
              if (hasMore) ...[
                SizedBox(height: 16.h),
                GestureDetector(
                  onTap: _openAllCategories,
                  child: Container(
                    width: double.infinity,
                    height: 46.h,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.primary),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      TKeys.viewAll.tr,
                      style: AppTextStyles.labelLarge
                          .copyWith(color: AppColors.primary),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _onCategoryTap(Map<String, dynamic> category) {
    final normalized = JobRepository.normalizeCategoryTree(
      Map<String, dynamic>.from(category),
    );
    final subs = (normalized['subcategories'] as List<dynamic>?) ?? const [];
    final catId = normalized['id'] is int
        ? normalized['id'] as int
        : int.tryParse(normalized['id']?.toString() ?? '');
    if (subs.isEmpty) {
      // No subcategories → go directly to Create Job
      Get.back();
      Get.toNamed(AppRoutes.createJob, arguments: {
        'category': normalized['name'] as String? ?? '',
        'job_category_id': catId,
      });
    } else {
      // Has subcategories → show optional subcategory picker
      Get.back();
      _SubcategorySheet.show(
        parentCategory: normalized,
        subcategories: subs
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    }
  }

  void _openAllCategories() {
    Get.back();
    _AllCategoriesScreen.go(_categories);
  }
}

// ─── Category Tile ────────────────────────────────────────────────────────────

class _CategoryTile extends StatelessWidget {
  final Map<String, dynamic> category;
  final VoidCallback onTap;

  const _CategoryTile({required this.category, required this.onTap});

  static const _colors = [
    Color(0xFF4A6CF7),
    Color(0xFF00B2A9),
    Color(0xFFFFB800),
    Color(0xFF7B61FF),
    Color(0xFFFF4D8B),
    Color(0xFF00C48C),
    Color(0xFFFF6B35),
    Color(0xFF2196F3),
    Color(0xFF9C27B0),
  ];

  @override
  Widget build(BuildContext context) {
    final name = category['name'] as String? ?? '';
    final imageUrl = category['image'] as String?;
    final id = (category['id'] as int?) ?? 0;
    final color = _colors[id % _colors.length];

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16.r),
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl != null && imageUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Icon(
                        Icons.work_outline_rounded,
                        size: 28.sp,
                        color: color),
                    errorWidget: (_, __, ___) => Icon(
                        Icons.work_outline_rounded,
                        size: 28.sp,
                        color: color),
                  )
                : Icon(Icons.work_outline_rounded,
                    size: 28.sp, color: color),
          ),
          SizedBox(height: 6.h),
          Text(
            name,
            style: AppTextStyles.labelSmall.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryLight,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ─── Subcategory Sheet ────────────────────────────────────────────────────────

class _SubcategorySheet extends StatelessWidget {
  final Map<String, dynamic> parentCategory;
  final List<Map<String, dynamic>> subcategories;

  const _SubcategorySheet({
    required this.parentCategory,
    required this.subcategories,
  });

  static void show({
    required Map<String, dynamic> parentCategory,
    required List<Map<String, dynamic>> subcategories,
  }) {
    Get.bottomSheet(
      _SubcategorySheet(
        parentCategory: parentCategory,
        subcategories: subcategories,
      ),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final parentName = parentCategory['name'] as String? ?? '';
    final catId = parentCategory['id'] is int
        ? parentCategory['id'] as int
        : int.tryParse(parentCategory['id']?.toString() ?? '');

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Get.back();
                    CreateJobCategorySheet.show();
                  },
                  child: Icon(Icons.arrow_back_ios_new_rounded,
                      size: 18.sp, color: AppColors.textPrimaryLight),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    parentName,
                    style: AppTextStyles.heading4
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    width: 30.w,
                    height: 30.w,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded,
                        size: 18.sp,
                        color: AppColors.textSecondaryLight),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
            // Subcategory is optional — allow create with category only.
            SizedBox(
              width: double.infinity,
              height: 44.h,
              child: OutlinedButton(
                onPressed: () {
                  Get.back();
                  Get.toNamed(AppRoutes.createJob, arguments: {
                    'category': parentName,
                    'job_category_id': catId,
                  });
                },
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  '${TKeys.continueText.tr} (${TKeys.optional.tr})',
                  style: AppTextStyles.labelLarge
                      .copyWith(color: AppColors.primary),
                ),
              ),
            ),
            SizedBox(height: 16.h),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: subcategories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12.w,
                mainAxisSpacing: 14.h,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (_, i) {
                final sub = subcategories[i];
                final subId = sub['id'] is int
                    ? sub['id'] as int
                    : int.tryParse(sub['id']?.toString() ?? '');
                return _CategoryTile(
                  category: sub,
                  onTap: () {
                    Get.back();
                    Get.toNamed(AppRoutes.createJob, arguments: {
                      'category': sub['name'] as String? ?? '',
                      'job_category_id': catId,
                      'subcategory_id': subId,
                    });
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ─── All Categories Full Screen ───────────────────────────────────────────────

class _AllCategoriesScreen extends StatelessWidget {
  final List<Map<String, dynamic>> categories;

  const _AllCategoriesScreen({required this.categories});

  static void go(List<Map<String, dynamic>> categories) {
    Get.to(
      () => _AllCategoriesScreen(categories: categories),
      transition: Transition.downToUp,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.screenBackground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: GestureDetector(
          onTap: () => AppNavigator.back(),
          child: Icon(Icons.arrow_back_ios_new_rounded,
              size: 20.sp, color: AppColors.textPrimaryLight),
        ),
        title: Text(
          TKeys.allCategories.tr,
          style: AppTextStyles.heading4
              .copyWith(color: AppColors.textPrimaryLight),
        ),
        centerTitle: true,
      ),
      body: GridView.builder(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 32.h),
        itemCount: categories.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 12.w,
          mainAxisSpacing: 16.h,
          childAspectRatio: 0.85,
        ),
        itemBuilder: (_, i) {
          final cat = categories[i];
          return _CategoryTile(
            category: cat,
            onTap: () => _onTap(cat),
          );
        },
      ),
    );
  }

  void _onTap(Map<String, dynamic> category) {
    final normalized = JobRepository.normalizeCategoryTree(
      Map<String, dynamic>.from(category),
    );
    final subs = (normalized['subcategories'] as List<dynamic>?) ?? const [];
    final catId = normalized['id'] is int
        ? normalized['id'] as int
        : int.tryParse(normalized['id']?.toString() ?? '');
    if (subs.isEmpty) {
      Get.back();
      Get.toNamed(AppRoutes.createJob, arguments: {
        'category': normalized['name'] as String? ?? '',
        'job_category_id': catId,
      });
    } else {
      Get.back();
      _SubcategorySheet.show(
        parentCategory: normalized,
        subcategories: subs
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    }
  }
}

