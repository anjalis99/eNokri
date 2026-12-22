import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../../localization/translation_keys.dart';
import '../../../models/job_model.dart';
import '../../../models/user_requirement_model.dart';
import '../../../repositories/job_repository.dart';
import '../../../repositories/location_repository.dart';
import '../../../repositories/user_requirement_repository.dart';
import '../../../routes/app_routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../utils/app_navigator.dart';
import '../../../../shared/card_status_row.dart';
import '../../../widgets/job_pipeline_count_chips.dart';
import '../../job_requests/widgets/job_request_card_widget.dart';

class JobSearchScreen extends StatefulWidget {
  const JobSearchScreen({super.key});

  @override
  State<JobSearchScreen> createState() => _JobSearchScreenState();
}

class _JobSearchScreenState extends State<JobSearchScreen> {
  final _searchController = TextEditingController();
  final _jobRepo = JobRepository();
  final _reqRepo = UserRequirementRepository();
  final _locationRepo = LocationRepository();
  final _focusNode = FocusNode();

  List<_SearchHit> _results = [];
  bool _isLoading = false;
  bool _hasSearched = false;
  String _activeQuery = '';
  Timer? _debounce;
  int _searchToken = 0;

  int? _selectedCityId;
  String? _selectedCityName;
  List<Map<String, dynamic>> _cities = [];
  bool _citiesLoading = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
      _preloadCities();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _preloadCities() async {
    if (_cities.isNotEmpty || _citiesLoading) return;
    setState(() => _citiesLoading = true);
    try {
      final list = await _locationRepo.getAllCities(perPage: 200);
      if (!mounted) return;
      setState(() {
        _cities = list;
        _citiesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _citiesLoading = false);
    }
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty && _selectedCityId == null) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _isLoading = false;
        _activeQuery = '';
      });
      return;
    }
    setState(() => _isLoading = true);
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => _search(query),
    );
  }

  Future<void> _search(String query) async {
    if (!mounted) return;
    if (query.isEmpty && _selectedCityId == null) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _isLoading = false;
        _activeQuery = '';
      });
      return;
    }

    final token = ++_searchToken;
    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _activeQuery = query;
    });

    try {
      final cityId = _selectedCityId;
      final activeF = _jobRepo.getJobs(
        tab: 'active',
        search: query.isEmpty ? null : query,
        cityId: cityId,
        perPage: 50,
      );
      final inactiveF = _jobRepo.getJobs(
        tab: 'inactive',
        search: query.isEmpty ? null : query,
        cityId: cityId,
        perPage: 50,
      );
      final requestsF = _reqRepo.getUserRequirements(
        search: query.isEmpty ? null : query,
        cityId: cityId,
        perPage: 50,
      );

      final activeRes = await activeF;
      final inactiveRes = await inactiveF;
      final requestsRes = await requestsF;

      if (!mounted || token != _searchToken) return;

      final q = query.toLowerCase();
      var jobs = <JobModel>[
        ...activeRes.data,
        ...inactiveRes.data,
      ];
      var requests = List<UserRequirementModel>.from(requestsRes.data);

      // Local refine for keyword + city (covers API that ignores city/search)
      if (q.isNotEmpty || cityId != null) {
        jobs = jobs.where((j) => _matchesJob(j, q, cityId)).toList();
        requests =
            requests.where((r) => _matchesRequest(r, q, cityId)).toList();
      }

      // Fallback: fetch without search and filter locally
      if (jobs.isEmpty && (q.isNotEmpty || cityId != null)) {
        final fallbackActive = await _jobRepo.getJobs(
          tab: 'active',
          cityId: cityId,
          perPage: 50,
        );
        final fallbackInactive = await _jobRepo.getJobs(
          tab: 'inactive',
          cityId: cityId,
          perPage: 50,
        );
        if (!mounted || token != _searchToken) return;
        jobs = [
          ...fallbackActive.data,
          ...fallbackInactive.data,
        ].where((j) => _matchesJob(j, q, cityId)).toList();
      }

      if (requests.isEmpty && (q.isNotEmpty || cityId != null)) {
        try {
          final allReqs = await _reqRepo.getUserRequirements(
            cityId: cityId,
            perPage: 50,
          );
          if (!mounted || token != _searchToken) return;
          requests =
              allReqs.data.where((r) => _matchesRequest(r, q, cityId)).toList();
        } catch (_) {}
      }

      final seen = <String>{};
      final uniqueJobs = <JobModel>[];
      for (final job in jobs) {
        if (seen.add(job.id)) uniqueJobs.add(job);
      }

      final hits = <_SearchHit>[
        ...uniqueJobs.map(_JobHit.new),
        ...requests.map(_RequestHit.new),
      ];

      setState(() {
        _results = hits;
        _isLoading = false;
        if (_searchController.text.trim().isEmpty &&
            _activeQuery.trim().isNotEmpty) {
          _searchController.value = TextEditingValue(
            text: _activeQuery,
            selection: TextSelection.collapsed(offset: _activeQuery.length),
          );
        }
      });
    } catch (_) {
      if (!mounted || token != _searchToken) return;
      setState(() {
        _results = [];
        _isLoading = false;
        if (_searchController.text.trim().isEmpty &&
            _activeQuery.trim().isNotEmpty) {
          _searchController.value = TextEditingValue(
            text: _activeQuery,
            selection: TextSelection.collapsed(offset: _activeQuery.length),
          );
        }
      });
    }
  }

  /// Every word must appear somewhere, so "waiter mumbai" (post + city typed
  /// together) still matches a waiter job in Mumbai.
  bool _matchesAllWords(String haystack, String q) => q
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .every(haystack.contains);

  bool _matchesJob(JobModel job, String q, int? cityId) {
    if (cityId != null) {
      final sameId = job.cityId == cityId;
      final sameName = _selectedCityName != null &&
          (job.city ?? '').toLowerCase().trim() ==
              _selectedCityName!.toLowerCase().trim();
      final inLocation = _selectedCityName != null &&
          [
            job.locationDisplay ?? '',
            job.location ?? '',
            job.city ?? '',
          ].join(' ').toLowerCase().contains(
                _selectedCityName!.toLowerCase().trim(),
              );
      if (!sameId && !sameName && !inLocation) return false;
    }
    if (q.isEmpty) return true;
    final haystack = [
      job.title,
      job.companyName ?? '',
      job.category ?? '',
      job.categoryTag ?? '',
      job.description ?? '',
      job.locationDisplay ?? '',
      job.location ?? '',
      job.city ?? '',
      job.state ?? '',
      job.jobType,
      job.jobTypeLabel,
      job.status,
      job.statusLabel ?? '',
      job.skills.join(' '),
      job.requiredSkillsText ?? '',
    ].join(' ').toLowerCase();
    return _matchesAllWords(haystack, q);
  }

  bool _matchesRequest(UserRequirementModel r, String q, int? cityId) {
    if (cityId != null) {
      final sameId = r.cityId == cityId;
      final sameName = _selectedCityName != null &&
          (r.cityName ?? '').toLowerCase().trim() ==
              _selectedCityName!.toLowerCase().trim();
      final inLocation = _selectedCityName != null &&
          [
            r.locationDisplay,
            r.locationLabel ?? '',
            r.cityName ?? '',
          ].join(' ').toLowerCase().contains(
                _selectedCityName!.toLowerCase().trim(),
              );
      if (!sameId && !sameName && !inLocation) return false;
    }
    if (q.isEmpty) return true;
    final haystack = [
      r.userName ?? '',
      r.category ?? '',
      r.categoryLabel,
      r.jobDetails ?? '',
      r.cityName ?? '',
      r.stateName ?? '',
      r.locationDisplay,
      r.locationLabel ?? '',
      r.status ?? '',
      r.statusLabel ?? '',
      r.skills.join(' '),
      r.categories.join(' '),
    ].join(' ').toLowerCase();
    return _matchesAllWords(haystack, q);
  }

  Future<void> _openCityPicker() async {
    await _preloadCities();
    if (!mounted) return;
    if (_cities.isEmpty) {
      Get.snackbar('', TKeys.noCitiesAvailable.tr);
      return;
    }

    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => _CitySearchSheet(
        cities: _cities,
        selectedCityId: _selectedCityId,
      ),
    );

    if (!mounted || picked == null) return;

    final id = picked['id'];
    final clear = picked['__clear'] == true;
    setState(() {
      if (clear) {
        _selectedCityId = null;
        _selectedCityName = null;
      } else {
        _selectedCityId = id is int ? id : int.tryParse('$id');
        _selectedCityName = (picked['name'] as String?)?.trim();
      }
    });
    _onChanged(_searchController.text);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 44.w,
        leading: GestureDetector(
          onTap: () => AppNavigator.back(),
          child: Padding(
            padding: EdgeInsets.only(left: 12.w),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20.sp,
              color: AppColors.textPrimaryLight,
            ),
          ),
        ),
        titleSpacing: 0,
        title: Container(
          height: 42.h,
          margin: EdgeInsets.only(right: 4.w),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: _focusNode.hasFocus
                  ? AppColors.primary
                  : AppColors.borderLight,
              width: _focusNode.hasFocus ? 1.5 : 1,
            ),
          ),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: _searchController,
            focusNode: _focusNode,
            onChanged: (v) {
              setState(() {});
              _onChanged(v);
            },
            style: AppTextStyles.inputText.copyWith(
              letterSpacing: 0.4,
              height: 1.3,
              color: AppColors.textPrimaryLight,
            ),
            cursorColor: AppColors.primary,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) {
              _debounce?.cancel();
              _search(v.trim());
            },
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              hintText: TKeys.searchJobsOrCityHint.tr,
              hintStyle: AppTextStyles.inputHint.copyWith(
                color: AppColors.textHintLight,
                letterSpacing: 0.2,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20.sp,
                color: AppColors.primary,
              ),
              prefixIconConstraints: BoxConstraints(
                minWidth: 40.w,
                minHeight: 40.h,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 8.w,
                vertical: 10.h,
              ),
            ),
          ),
        ),
        actions: [
          AnimatedOpacity(
            opacity: _searchController.text.isNotEmpty ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            child: IconButton(
              icon: Icon(
                Icons.close_rounded,
                size: 20.sp,
                color: AppColors.textSecondaryLight,
              ),
              onPressed: () {
                _searchController.clear();
                _activeQuery = '';
                _onChanged('');
                setState(() {});
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _CityFilterBar(
            cityName: _selectedCityName,
            isLoading: _citiesLoading,
            onTap: _openCityPicker,
            onClear: () {
              setState(() {
                _selectedCityId = null;
                _selectedCityName = null;
              });
              _onChanged(_searchController.text);
            },
          ),
          if (_activeQuery.trim().isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _activeQuery.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: AppColors.textPrimaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          Expanded(child: _buildBody(isDark)),
        ],
      ),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        itemCount: 6,
        separatorBuilder: (_, __) => SizedBox(height: 10.h),
        itemBuilder: (_, __) => const _ShimmerJobTile(),
      );
    }

    if (!_hasSearched) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72.w,
                height: 72.w,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.travel_explore_rounded,
                  size: 36.sp,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                TKeys.searchJobsOrCityHint.tr,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.textPrimaryLight,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                TKeys.searchByCity.tr,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_results.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 64.sp,
                color: AppColors.textHintLight,
              ),
              SizedBox(height: 12.h),
              Text(
                TKeys.noSearchResults.tr,
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.textPrimaryLight,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                TKeys.tryDifferentKeywordOrCity.tr,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final jobs = _results.whereType<_JobHit>().toList();
    final requests = _results.whereType<_RequestHit>().toList();

    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
      children: [
        if (jobs.isNotEmpty) ...[
          _SectionHeader(
            title: TKeys.jobsSection.tr,
            count: jobs.length,
          ),
          SizedBox(height: 8.h),
          ...jobs.map(
            (hit) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: _JobTile(job: hit.job),
            ),
          ),
        ],
        if (requests.isNotEmpty) ...[
          if (jobs.isNotEmpty) SizedBox(height: 6.h),
          _SectionHeader(
            title: TKeys.jobRequests.tr,
            count: requests.length,
          ),
          SizedBox(height: 8.h),
          ...requests.map(
            (hit) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: GestureDetector(
                onTap: () => Get.toNamed(
                  AppRoutes.jobRequestDetail,
                  arguments: {
                    'id': hit.request.id,
                    'preview': hit.request,
                  },
                ),
                child: JobRequestCardWidget(request: hit.request),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── City filter chip bar ──────────────────────────────────────────────────

class _CityFilterBar extends StatelessWidget {
  final String? cityName;
  final bool isLoading;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _CityFilterBar({
    required this.cityName,
    required this.isLoading,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final selected = cityName != null && cityName!.isNotEmpty;
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
      child: Row(
        children: [
          Flexible(
            child: GestureDetector(
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.12)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.borderLight,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 16.sp,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondaryLight,
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        selected ? cityName! : TKeys.allCities.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: selected
                              ? AppColors.primary
                              : AppColors.textSecondaryLight,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isLoading) ...[
                      SizedBox(width: 8.w),
                      SizedBox(
                        width: 12.w,
                        height: 12.w,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ] else ...[
                      SizedBox(width: 4.w),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18.sp,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textHintLight,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (selected) ...[
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: onClear,
              child: Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 16.sp,
                  color: AppColors.textSecondaryLight,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
        ),
        SizedBox(width: 8.w),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Text(
            '$count',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CitySearchSheet extends StatefulWidget {
  final List<Map<String, dynamic>> cities;
  final int? selectedCityId;

  const _CitySearchSheet({
    required this.cities,
    this.selectedCityId,
  });

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  final _ctrl = TextEditingController();
  late List<Map<String, dynamic>> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = List.from(widget.cities);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _filter(String q) {
    final query = q.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filtered = List.from(widget.cities);
      } else {
        _filtered = widget.cities.where((c) {
          final name = (c['name'] as String? ?? '').toLowerCase();
          final label = (c['label'] as String? ?? '').toLowerCase();
          return name.contains(query) || label.contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            SizedBox(height: 10.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      TKeys.selectCityTitle.tr,
                      style: AppTextStyles.heading4.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, {
                      '__clear': true,
                    }),
                    child: Text(
                      TKeys.allCities.tr,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: TextField(
                controller: _ctrl,
                onChanged: _filter,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: TKeys.searchPlaceholder.tr,
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.surfaceLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(color: AppColors.borderLight),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(color: AppColors.borderLight),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                    borderSide: BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                ),
              ),
            ),
            SizedBox(height: 8.h),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Text(
                        TKeys.noSearchResults.tr,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondaryLight,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 16.h),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: AppColors.dividerLight,
                      ),
                      itemBuilder: (_, i) {
                        final city = _filtered[i];
                        final id = city['id'];
                        final cityId =
                            id is int ? id : int.tryParse('$id');
                        final name = (city['name'] as String? ?? '').trim();
                        final selected = cityId != null &&
                            cityId == widget.selectedCityId;
                        return ListTile(
                          onTap: () => Navigator.pop(context, city),
                          leading: Icon(
                            Icons.location_city_rounded,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textSecondaryLight,
                          ),
                          title: Text(
                            name,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          trailing: selected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColors.primary,
                                  size: 20.sp,
                                )
                              : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

sealed class _SearchHit {}

class _JobHit extends _SearchHit {
  final JobModel job;
  _JobHit(this.job);
}

class _RequestHit extends _SearchHit {
  final UserRequirementModel request;
  _RequestHit(this.request);
}

class _JobTile extends StatelessWidget {
  final JobModel job;
  const _JobTile({required this.job});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final location = (job.locationDisplay ??
            job.location ??
            job.city ??
            '')
        .trim();
    return GestureDetector(
      onTap: () => Get.toNamed(
        AppRoutes.jobDetail,
        arguments: {
          'jobId': job.id,
          'preview': job.toDetailPreview(),
        },
      ),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: job.companyLogo != null && job.companyLogo!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: job.companyLogo!,
                          width: 44.w,
                          height: 44.w,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              _LogoFallback(name: job.companyName ?? job.title),
                        )
                      : _LogoFallback(name: job.companyName ?? job.title),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CardStatusRow(
                        content: JobTitleWithPipelineCounts.fromJob(
                          job,
                          title: Text(
                            job.title,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        status: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: job.isActive
                                ? AppColors.activeStatus
                                : AppColors.inactiveStatus,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            job.isActive ? TKeys.jobActive.tr : TKeys.jobInactive.tr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10.sp,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      if ((job.companyName ?? '').isNotEmpty) ...[
                        SizedBox(height: 2.h),
                        Text(
                          job.companyName!,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      SizedBox(height: 6.h),
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 4.h,
                        children: [
                          if (location.isNotEmpty)
                            _Tag(
                              icon: Icons.location_on_outlined,
                              label: location,
                            ),
                          if (job.jobType.isNotEmpty)
                            _Tag(
                              icon: Icons.work_outline_rounded,
                              label: job.jobTypeLabel,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Tag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.sp, color: AppColors.textSecondaryLight),
        SizedBox(width: 3.w),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 140.w),
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondaryLight,
              fontSize: 11.sp,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _LogoFallback extends StatelessWidget {
  final String name;
  const _LogoFallback({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44.w,
      height: 44.w,
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(8.r),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'J',
        style: AppTextStyles.labelLarge.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ShimmerJobTile extends StatelessWidget {
  const _ShimmerJobTile();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? Colors.grey[800]! : Colors.grey[300]!;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(8.r),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 14.h, width: double.infinity, color: base),
                SizedBox(height: 6.h),
                Container(height: 11.h, width: 120.w, color: base),
                SizedBox(height: 8.h),
                Container(height: 11.h, width: 160.w, color: base),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
