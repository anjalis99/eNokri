import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../repositories/job_repository.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../widgets/common_button.dart';
import '../../../widgets/employer_form_layout.dart';
import 'job_card_elements.dart';

/// Bottom sheet for picking a job category before creating a job.
/// Loads categories from API. Shows first 6 tiles + "View All" if more exist.
class CreateJobCategorySheet extends StatefulWidget {
  const CreateJobCategorySheet({super.key});

  static void show() {
    Get.bottomSheet(
      const CreateJobCategorySheet(),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.sheetRadius),
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<CreateJobCategorySheet> createState() => _CreateJobCategorySheetState();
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
    final List<Map<String, dynamic>> displayed = hasMore
        ? _categories.take(_previewCount).toList()
        : _categories;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.sheetRadius),
          ),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        child: SingleChildScrollView(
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
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        TKeys.createByCategories.tr,
                        style: AppTextStyles.heading3,
                      ),
                    ),
                  ),
                  _CategoryCloseButton(),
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
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                )
              else if (_error != null)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  child: Column(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 32.sp,
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        TKeys.failedToLoadCategories.tr,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      GestureDetector(
                        onTap: () => _loadCategories(forceRefresh: true),
                        child: Text(
                          TKeys.retry.tr,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                _CategoryGrid(
                  count: displayed.length,
                  itemBuilder: (index) => _CategoryTile(
                    category: displayed[index],
                    onTap: () => _onCategoryTap(displayed[index]),
                  ),
                ),
                if (hasMore) ...[
                  const SizedBox(height: 16),
                  AppButton(
                    label: TKeys.viewAll.tr,
                    isOutlined: true,
                    backgroundColor: AppColors.secondary,
                    onPressed: _openAllCategories,
                  ),
                ],
              ],
            ],
          ),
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
      Get.toNamed(
        AppRoutes.createJob,
        arguments: {
          'category': normalized['name'] as String? ?? '',
          'job_category_id': catId,
        },
      );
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

class _CategoryCloseButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    onPressed: () => Get.back(),
    icon: const Icon(Icons.close_rounded, size: 22),
  );
}

class _CategoryGrid extends StatelessWidget {
  final int count;
  final Widget Function(int index) itemBuilder;

  const _CategoryGrid({required this.count, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final largeText = MediaQuery.textScalerOf(context).scale(14) >= 24;
        final columns = constraints.maxWidth >= (largeText ? 560 : 360)
            ? 3
            : constraints.maxWidth >= (largeText ? 340 : 230)
            ? 2
            : 1;
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var index = 0; index < count; index++)
              SizedBox(width: width, child: itemBuilder(index)),
          ],
        );
      },
    );
  }
}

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

    return JobCardSurface(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Icon(
                        Icons.work_outline_rounded,
                        size: 24,
                        color: color,
                      ),
                      errorWidget: (_, __, ___) => Icon(
                        Icons.work_outline_rounded,
                        size: 24,
                        color: color,
                      ),
                    )
                  : Icon(Icons.work_outline_rounded, size: 24, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium,
            ),
          ],
        ),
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
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.sheetRadius),
        ),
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
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.sheetRadius),
          ),
        ),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        child: SingleChildScrollView(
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
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: () {
                      Get.back();
                      CreateJobCategorySheet.show();
                    },
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(parentName, style: AppTextStyles.heading3),
                    ),
                  ),
                  _CategoryCloseButton(),
                ],
              ),
              SizedBox(height: 20.h),
              // Subcategory is optional — allow create with category only.
              AppButton(
                label: '${TKeys.continueText.tr} (${TKeys.optional.tr})',
                isOutlined: true,
                backgroundColor: AppColors.secondary,
                onPressed: () {
                  Get.back();
                  Get.toNamed(
                    AppRoutes.createJob,
                    arguments: {
                      'category': parentName,
                      'job_category_id': catId,
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              _CategoryGrid(
                count: subcategories.length,
                itemBuilder: (i) {
                  final sub = subcategories[i];
                  final subId = sub['id'] is int
                      ? sub['id'] as int
                      : int.tryParse(sub['id']?.toString() ?? '');
                  return _CategoryTile(
                    category: sub,
                    onTap: () {
                      Get.back();
                      Get.toNamed(
                        AppRoutes.createJob,
                        arguments: {
                          'category': sub['name'] as String? ?? '',
                          'job_category_id': catId,
                          'subcategory_id': subId,
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),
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
      appBar: employerFormAppBar(
        context,
        TKeys.allCategories.tr,
        IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => AppNavigator.back(),
        ),
      ),
      body: SafeArea(
        top: false,
        child: JobContentWidth(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) {
              final category = categories[index];
              return _CategoryTile(
                category: category,
                onTap: () => _onTap(category),
              );
            },
          ),
        ),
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
      Get.toNamed(
        AppRoutes.createJob,
        arguments: {
          'category': normalized['name'] as String? ?? '',
          'job_category_id': catId,
        },
      );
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
