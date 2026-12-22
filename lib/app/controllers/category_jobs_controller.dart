import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/api_service.dart';
import '../data/job_category_model.dart';
import '../data/job_model.dart';
import '../data/job_recommendation.dart';
import '../data/jobs_fetcher.dart';
import '../data/jobs_query_params.dart';
import '../data/jobs_response_parser.dart';
import '../routes/app_pages.dart';
import '../services/analytics_logger.dart';
import '../utils/app_utils.dart';
import '../utils/seeker_scroll.dart';
import '../widgets/job_filter_sheet.dart';

class CategoryJobsController extends GetxController {
  CategoryJobsController({
    JobsFetcher? fetcher,
    ApiService? apiService,
    int? defaultCityId,
    Map<String, dynamic>? args,
  }) : _fetcher = fetcher,
       _apiService = apiService,
       _defaultCityId = defaultCityId,
       _args = args;

  /// Main list jobs above which the recommended carousel is inserted.
  static const int recommendedAfterIndex = 3;

  final JobsFetcher? _fetcher;
  final ApiService? _apiService;
  final int? _defaultCityId;
  final Map<String, dynamic>? _args;

  final RxString pageTitle = ''.obs;
  final RxString categoryName = ''.obs;
  final RxList<JobModel> jobs = <JobModel>[].obs;
  /// From page 1 of GET /job-categories/{id}/jobs; kept while paginating.
  final RxList<JobModel> recommendedJobs = <JobModel>[].obs;
  final Rxn<RecommendedMeta> recommendedMeta = Rxn<RecommendedMeta>();
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = true.obs;
  final RxBool hasError = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool hasActiveFilters = false.obs;

  final RxBool isAllJobs = false.obs;
  final RxBool isSearchOpen = false.obs;
  final RxString searchText = ''.obs;
  final RxString cityText = ''.obs;
  /// Last post + city label sent to GET /jobs/filters.
  final RxString activeQuery = ''.obs;
  /// Job title / post keyword (`search`).
  final searchCtrl = TextEditingController();
  /// City name (`location`, partial match).
  final cityCtrl = TextEditingController();
  String _lastSearchKey = '|';
  late final ScrollController scrollController;
  final searchFocusNode = FocusNode();

  /// Subcategory chips for parent-category browse (optional).
  final RxList<SubcategoryModel> subcategories = <SubcategoryModel>[].obs;
  /// null = all jobs in parent (`parent_category_id` only).
  final RxnInt selectedSubcategoryId = RxnInt();

  JobsQueryParams _query = const JobsQueryParams();
  int _currentPage = 1;
  static const int _perPage = 20;
  Timer? _searchDebounce;

  int? _categoryId;
  int? _subcategoryId;
  int? _openedCategoryId;
  int? _openedSubcategoryId;
  bool _openedAllJobs = false;

  bool get showSubcategoryChips =>
      !isAllJobs.value && subcategories.isNotEmpty && _categoryId != null;

  /// Category or subcategory id used as `{id}` on /job-categories/{id}/...
  int? get browseId =>
      isAllJobs.value ? null : (_effectiveSubcategoryId ?? _categoryId);

  bool get isCategoryBrowse => browseId != null;

  /// List position of the carousel, or null when it should not be shown.
  int? get recommendedSectionIndex {
    if (jobs.isEmpty || recommendedJobs.isEmpty) return null;
    return jobs.length < recommendedAfterIndex
        ? jobs.length
        : recommendedAfterIndex;
  }

  /// Empty main list: recommendations replace the normal empty state.
  bool get showRecommendedInsteadOfEmpty =>
      jobs.isEmpty &&
      recommendedJobs.isNotEmpty &&
      activeQuery.value.trim().isEmpty;

  bool get canSeeAllRecommended =>
      isCategoryBrowse && (recommendedMeta.value?.seeAllAvailable ?? false);

  JobFilterResult? get currentFilter => JobFilterResult(
        cityId: _query.cityId,
        localityId: _query.localityId,
        localityType: _query.localityType,
        minSalary: _query.minSalary,
        maxSalary: _query.maxSalary,
        jobType: _query.jobType,
      );

  bool get _hasSheetFilters =>
      _query.cityId != null ||
      _query.localityId != null ||
      _query.minSalary != null ||
      _query.maxSalary != null ||
      (_query.jobType != null && _query.jobType!.isNotEmpty);

  /// Category browse: GET /job-categories/{id}/jobs (main list +
  /// recommendations). All Jobs: GET /jobs/filters.
  String _listEndpoint(JobsQueryParams params) {
    final id = browseId;
    if (id != null) {
      return params.copyWith(cityId: _browseCityId).toCategoryJobsEndpoint(id);
    }
    return params.toFiltersEndpoint();
  }

  int? get _browseCityId => _query.cityId ?? _defaultCityId;

  Future<dynamic> _fetchJobsPage(String endpoint) {
    final fetcher = _fetcher;
    if (fetcher != null) return fetcher(endpoint);

    final api = _apiService ?? ApiService();
    // The public feed lists jobs nationwide without the seeker's profile city.
    return isAllJobs.value ? api.get(endpoint) : api.getAuth(endpoint);
  }

  @override
  void onInit() {
    super.onInit();
    scrollController = ScrollController();
    searchCtrl.addListener(_onSearchTextChanged);
    cityCtrl.addListener(_onSearchTextChanged);

    ready = _bootstrap();
  }

  /// Completes after the first load triggered by [onInit].
  late final Future<void> ready;

  /// True when this controller was opened with the same arguments and city.
  bool matchesArgs(dynamic args, {int? defaultCityId}) {
    if (args is! Map) return false;
    final cat = _readInt(args['categoryId']);
    final sub = _readInt(args['subcategoryId']);
    final all = args['isAllJobs'] == true;
    return cat == _openedCategoryId &&
        sub == _openedSubcategoryId &&
        all == _openedAllJobs &&
        (all || defaultCityId == _defaultCityId);
  }

  Future<void> _bootstrap() async {
    final args = _args ?? Get.arguments;
    int? minSalary;
    int? maxSalary;
    String? jobType;
    var forceFetch = false;

    if (args is Map) {
      _subcategoryId = _readInt(args['subcategoryId']);
      _categoryId = _readInt(args['categoryId']);
      _openedCategoryId = _categoryId;
      _openedSubcategoryId = _subcategoryId;
      _openedAllJobs = args['isAllJobs'] == true;
      selectedSubcategoryId.value = _subcategoryId;

      final title = args['title'] as String?;
      final catName = (args['categoryName'] as String?) ?? '';
      categoryName.value = catName;
      pageTitle.value = (args['subcategory'] as String?) ??
          (catName.isNotEmpty ? catName : null) ??
          (title != null && title.isNotEmpty ? title : '');

      isAllJobs.value = args['isAllJobs'] == true;
      minSalary = _readInt(args['minSalary']);
      maxSalary = _readInt(args['maxSalary']);
      jobType = (args['jobType'] as String?)?.trim();
      if (jobType != null && jobType.isEmpty) jobType = null;
      forceFetch = args['forceFetch'] == true ||
          minSalary != null ||
          maxSalary != null ||
          jobType != null;

      final subs = args['subcategories'];
      if (subs is List<SubcategoryModel>) {
        subcategories.assignAll(subs);
      } else if (subs is List) {
        subcategories.assignAll(subs.whereType<SubcategoryModel>());
      }

      final preloaded = args['preloadedJobs'];
      if (!forceFetch && preloaded is List<JobModel>) {
        jobs.value = List<JobModel>.from(preloaded);
        isLoading.value = false;
        hasMore.value = false;
        // Category browse still needs page 1 for recommendations.
        if (isAllJobs.value) return;
      }
    }

    _query = JobsQueryParams(
      categoryId: isAllJobs.value ? null : _effectiveCategoryId,
      subcategoryId: isAllJobs.value ? null : _effectiveSubcategoryId,
      minSalary: minSalary,
      maxSalary: maxSalary,
      jobType: jobType,
      perPage: _perPage,
    );

    await fetchJobs(refresh: true);
  }

  int? get _effectiveCategoryId {
    // When a subcategory is selected, do NOT send parent (API 422).
    if (_effectiveSubcategoryId != null) return null;
    return _categoryId;
  }

  int? get _effectiveSubcategoryId =>
      selectedSubcategoryId.value ?? _subcategoryId;

  int? _readInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  /// Chip: All (parent) or a specific subcategory.
  Future<void> selectSubcategoryFilter(int? subId) async {
    if (isAllJobs.value || _categoryId == null) return;
    if (selectedSubcategoryId.value == subId) return;

    selectedSubcategoryId.value = subId;
    _subcategoryId = subId;

    if (subId == null) {
      pageTitle.value =
          categoryName.value.isNotEmpty ? categoryName.value : pageTitle.value;
    } else {
      final match = subcategories.where((s) => s.id == subId);
      if (match.isNotEmpty) {
        pageTitle.value = match.first.name;
      }
    }

    _query = JobsQueryParams(
      categoryId: subId == null ? _categoryId : null,
      subcategoryId: subId,
      cityId: _query.cityId,
      localityId: _query.localityId,
      localityType: _query.localityType,
      minSalary: _query.minSalary,
      maxSalary: _query.maxSalary,
      jobType: _query.jobType,
      search: _query.search,
      cityName: _query.cityName,
      perPage: _perPage,
    );
    await fetchJobs(refresh: true);
  }

  bool onScrollNotification(ScrollNotification notification) {
    if (jobs.isEmpty || isLoading.value) return false;
    if (SeekerScroll.shouldLoadMore(notification)) {
      loadMore();
    }
    return false;
  }

  Future<void> fetchJobs({bool refresh = false}) async {
    if (refresh) {
      // Keep the current list on screen so pull-to-refresh / chip changes
      // do not flash a full skeleton and jump the scroll position.
      final keepVisible = jobs.isNotEmpty;
      if (!keepVisible) isLoading.value = true;
      hasError.value = false;
      errorMessage.value = '';
      _currentPage = 1;
      hasMore.value = true;
      if (!keepVisible) {
        jobs.clear();
        recommendedJobs.clear();
        recommendedMeta.value = null;
      }
    }
    try {
      final params = _query.copyWith(
        categoryId: isAllJobs.value ? null : _effectiveCategoryId,
        subcategoryId: isAllJobs.value ? null : _effectiveSubcategoryId,
        clearCategoryId: isAllJobs.value || _effectiveCategoryId == null,
        clearSubcategoryId:
            isAllJobs.value || _effectiveSubcategoryId == null,
        page: _currentPage,
        perPage: _perPage,
      );
      final endpoint = _listEndpoint(params);
      debugPrint(
        '[CategoryJobs] GET $endpoint '
        '(cat=$_categoryId sub=${_effectiveSubcategoryId} all=${isAllJobs.value})',
      );

      final response = await _fetchJobsPage(endpoint);

      if (JobsResponseParser.isOk(response)) {
        final parsed = JobsResponseParser.parseItems(response);
        debugPrint('[CategoryJobs] loaded ${parsed.length} jobs');
        if (refresh || _currentPage == 1) {
          jobs.value = parsed;
          // recommended_jobs is only filled on page 1; replace, never merge.
          if (isCategoryBrowse) {
            recommendedJobs.assignAll(
              JobsResponseParser.parseRecommended(response),
            );
            recommendedMeta.value =
                JobsResponseParser.parseRecommendedMeta(response);
          } else {
            recommendedJobs.clear();
            recommendedMeta.value = null;
          }
        } else {
          jobs.addAll(parsed);
        }
        _updatePagination(
          JobsResponseParser.parsePagination(response),
          receivedCount: JobsResponseParser.parseRawItems(response).length,
        );
        hasActiveFilters.value = _hasSheetFilters;
      } else {
        errorMessage.value =
            JobsResponseParser.errorMessage(response) ?? 'jobs_load_failed'.tr;
        if (jobs.isEmpty) hasError.value = true;
      }
    } catch (e) {
      errorMessage.value = AppUtils.sanitizeErrorMessage(e.toString());
      if (jobs.isEmpty) hasError.value = true;
      debugPrint('[CategoryJobs] error: $e');
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  void _onSearchTextChanged() {
    searchText.value = searchCtrl.text;
    cityText.value = cityCtrl.text;
    if (!isAllJobs.value) return;

    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      applySearch(searchCtrl.text, city: cityCtrl.text);
    });
  }

  void toggleSearch() {
    isSearchOpen.value = !isSearchOpen.value;
    if (isSearchOpen.value) {
      searchFocusNode.canRequestFocus = true;
      Future.microtask(() {
        if (isSearchOpen.value && !isClosed) {
          searchFocusNode.requestFocus();
        }
      });
    } else {
      blurSearchField();
    }
  }

  void blurSearchField() {
    if (searchFocusNode.hasFocus) {
      searchFocusNode.unfocus();
    }
    FocusManager.instance.primaryFocus?.unfocus();
    if (!isSearchOpen.value) {
      searchFocusNode.canRequestFocus = false;
    }
  }

  /// Post-wise (`search`), city-wise (`location`), or both together.
  Future<void> applySearch(String query, {String city = ''}) async {
    if (!isAllJobs.value) return;
    final q = query.trim();
    final c = city.trim();
    activeQuery.value = [q, c].where((s) => s.isNotEmpty).join(' • ');
    if (q.isNotEmpty || c.isNotEmpty) {
      isSearchOpen.value = true;
    }
    final key = '$q|$c';
    if (key == _lastSearchKey) return;
    _lastSearchKey = key;

    _query = _query.copyWith(
      search: q.isEmpty ? null : q,
      clearSearch: q.isEmpty,
      cityName: c.isEmpty ? null : c,
      clearCityName: c.isEmpty,
    );
    _currentPage = 1;
    await fetchJobs(refresh: true);

    // Post box only and nothing matched: the text may be a city ("Mumbai").
    if (q.isNotEmpty &&
        c.isEmpty &&
        jobs.isEmpty &&
        !hasError.value &&
        _lastSearchKey == key) {
      _query = _query.copyWith(clearSearch: true, cityName: q);
      _currentPage = 1;
      await fetchJobs(refresh: true);
    }
  }

  Future<void> clearSearch() async {
    _searchDebounce?.cancel();
    searchCtrl.removeListener(_onSearchTextChanged);
    searchCtrl.clear();
    searchText.value = '';
    searchCtrl.addListener(_onSearchTextChanged);
    await applySearch('', city: cityCtrl.text);
  }

  Future<void> clearCity() async {
    _searchDebounce?.cancel();
    cityCtrl.removeListener(_onSearchTextChanged);
    cityCtrl.clear();
    cityText.value = '';
    cityCtrl.addListener(_onSearchTextChanged);
    await applySearch(searchCtrl.text);
  }

  void submitSearch() {
    _searchDebounce?.cancel();
    applySearch(searchCtrl.text, city: cityCtrl.text);
  }

  void _updatePagination(
    Map<String, dynamic>? pagination, {
    required int receivedCount,
  }) {
    hasMore.value = JobsResponseParser.hasMorePages(
      pagination,
      page: _currentPage,
      receivedCount: receivedCount,
      perPage: _perPage,
    );
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || isLoading.value || !hasMore.value) {
      return;
    }
    isLoadingMore.value = true;
    _currentPage++;
    try {
      final params = _query.copyWith(
        categoryId: isAllJobs.value ? null : _effectiveCategoryId,
        subcategoryId: isAllJobs.value ? null : _effectiveSubcategoryId,
        clearCategoryId: isAllJobs.value || _effectiveCategoryId == null,
        clearSubcategoryId:
            isAllJobs.value || _effectiveSubcategoryId == null,
        page: _currentPage,
        perPage: _perPage,
      );
      final response = await _fetchJobsPage(_listEndpoint(params));
      if (JobsResponseParser.isOk(response)) {
        final parsed = JobsResponseParser.parseItems(response);
        final seen = jobs.map((job) => job.id).toSet();
        final extra = parsed.where((job) => seen.add(job.id)).toList();
        jobs.addAll(extra);
        _updatePagination(
          JobsResponseParser.parsePagination(response),
          receivedCount: JobsResponseParser.parseRawItems(response).length,
        );
      } else {
        _currentPage--;
      }
    } catch (_) {
      _currentPage--;
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> applyFilters(JobFilterResult result) async {
    final existingSearch = _query.search;
    final existingCity = _query.cityName;
    final categoryId = isAllJobs.value ? null : _effectiveCategoryId;
    final subcategoryId = isAllJobs.value ? null : _effectiveSubcategoryId;
    if (result.isEmpty) {
      _query = JobsQueryParams(
        categoryId: categoryId,
        subcategoryId: subcategoryId,
        search: existingSearch,
        cityName: existingCity,
        perPage: _perPage,
      );
    } else {
      _query = result.toQueryParams(perPage: _perPage).copyWith(
            search: existingSearch,
            cityName: existingCity,
            categoryId: categoryId,
            subcategoryId: subcategoryId,
            clearCategoryId: categoryId == null,
            clearSubcategoryId: subcategoryId == null,
          );
    }
    _currentPage = 1;
    await fetchJobs(refresh: true);
  }

  Future<void> openFilterSheet() async {
    final result = await JobFilterSheet.show(initial: currentFilter);
    if (result != null) {
      await applyFilters(result);
    }
  }

  void openSeeAllRecommended() {
    final id = browseId;
    if (id == null) return;
    final basedOn = recommendedMeta.value?.basedOn ?? '';
    final cityId = _browseCityId;
    Get.toNamed(
      Routes.recommendedJobs,
      arguments: {
        'categoryId': id,
        'basedOn': basedOn.isNotEmpty ? basedOn : pageTitle.value,
        if (cityId != null) 'cityId': cityId,
        if (_query.localityId != null) 'localityId': _query.localityId,
        if (_query.localityType != null) 'localityType': _query.localityType,
      },
    );
  }

  void onRecommendedTap(JobModel job) {
    AnalyticsLogger.recommendedJobClick(job, sourceCategoryId: browseId);
    Get.toNamed(Routes.jobDetail, arguments: job);
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchCtrl.removeListener(_onSearchTextChanged);
    cityCtrl.removeListener(_onSearchTextChanged);
    searchCtrl.dispose();
    cityCtrl.dispose();
    searchFocusNode.dispose();
    scrollController.dispose();
    super.onClose();
  }
}
