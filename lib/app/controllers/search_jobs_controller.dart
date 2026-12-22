import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/api_service.dart';
import '../data/job_model.dart';
import '../data/jobs_query_params.dart';
import '../data/jobs_response_parser.dart';
import '../data/location_models.dart';
import '../utils/app_utils.dart';
import 'home_controller.dart';

class SearchJobsController extends GetxController {
  SearchJobsController({ApiService? apiService}) : _api = apiService ?? ApiService();

  final ApiService _api;
  /// Job title / post keyword.
  final searchCtrl = TextEditingController();
  final searchFocus = FocusNode();
  final RxString searchText = ''.obs;

  /// City name (sent as `location`, partial match on the API).
  final cityCtrl = TextEditingController();
  final RxString cityText = ''.obs;
  final RxList<CityItem> availableCities = <CityItem>[].obs;
  final Rxn<CityItem> selectedCity = Rxn<CityItem>();
  final RxBool isLoadingCities = false.obs;
  final RxString cityLoadError = ''.obs;

  /// Last post + city label actually sent to the search API. Independent of
  /// the live TextFields so results keep showing it after the response.
  final RxString activeQuery = ''.obs;
  final RxList<JobModel> results = <JobModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMsg = ''.obs;

  Timer? _debounce;
  Future<void>? _cityRequest;
  int _searchSeq = 0;
  static const int _perPage = 50;
  static const int _maxCityMatches = 3;

  @override
  void onInit() {
    super.onInit();
    searchCtrl.addListener(_onEditingChanged);
    cityCtrl.addListener(_onEditingChanged);
    searchFocus.addListener(_guardFocus);
    // Default: only Search tab may focus this field.
    searchFocus.canRequestFocus = false;
    loadCities();
  }

  /// If focus returns here after Back while another tab is open, drop it.
  void _guardFocus() {
    if (!searchFocus.hasFocus) return;
    try {
      if (Get.isRegistered<HomeController>()) {
        if (Get.find<HomeController>().tabIndex.value != 1) {
          searchFocus.unfocus();
          AppUtils.hideKeyboard();
        }
      }
    } catch (_) {}
  }

  Future<void> loadCities() {
    return _cityRequest ??= _fetchCities().whenComplete(() {
      _cityRequest = null;
    });
  }

  Future<void> _fetchCities() async {
    isLoadingCities.value = true;
    cityLoadError.value = '';
    try {
      availableCities.assignAll(await LocationApi.fetchCities(_api));
      if (availableCities.isEmpty) cityLoadError.value = 'no_city_found'.tr;
    } catch (_) {
      cityLoadError.value = 'jobs_load_failed'.tr;
    } finally {
      isLoadingCities.value = false;
    }
  }

  Future<List<CityItem>> searchCities(String query) =>
      LocationApi.fetchCities(_api, search: query);

  void selectCity(CityItem city) {
    final previousText = cityCtrl.text;
    selectedCity.value = city;
    cityCtrl.text = city.name;
    if (previousText == city.name) _onTextChanged();
  }

  bool get hasInput =>
      searchText.value.trim().isNotEmpty || cityText.value.trim().isNotEmpty;

  void _onEditingChanged() {
    // Focusing the field can move the cursor without changing the query.
    if (searchCtrl.text == searchText.value && cityCtrl.text == cityText.value) {
      return;
    }
    _onTextChanged();
  }

  void _onTextChanged() {
    searchText.value = searchCtrl.text;
    cityText.value = cityCtrl.text;

    _debounce?.cancel();
    _searchSeq++; // Invalidate an in-flight response as soon as input changes.
    final post = searchCtrl.text.trim();
    final city = cityCtrl.text.trim();
    if (selectedCity.value != null && selectedCity.value!.name != city) {
      selectedCity.value = null;
    }
    if (!hasInput) {
      _searchSeq++;
      _resetSearchState();
      return;
    }

    isLoading.value = true;
    errorMsg.value = '';
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _searchFromApi(post, city: city);
    });
  }

  String _label(String post, String city) =>
      [post, city].where((value) => value.isNotEmpty).join(' • ');

  /// Post-wise, city-wise, or both (`search` + `location` on /jobs/filters).
  /// A post-only query is also tried as a city so "Mumbai" in the main box
  /// still finds Mumbai jobs.
  Future<void> _searchFromApi(String query, {String city = ''}) async {
    final post = query.trim();
    final cityName = city.trim();
    if (post.isEmpty && cityName.isEmpty) return;

    final seq = ++_searchSeq;
    activeQuery.value = _label(post, cityName);
    isLoading.value = true;
    errorMsg.value = '';
    try {
      final api = _api;
      final responses = <dynamic>[];

      Future<dynamic> fetch(JobsQueryParams query) =>
          _safeGet(api, query.toFiltersEndpoint());

      final cityChoice = selectedCity.value;
      final cityId = cityChoice?.id;
      if (cityId != null) {
        responses.add(await fetch(JobsQueryParams(
          search: post.isEmpty ? null : post,
          cityId: cityId,
          perPage: _perPage,
        )));
      } else if (post.isNotEmpty && cityName.isNotEmpty) {
        responses.add(await fetch(
          JobsQueryParams(search: post, cityName: cityName, perPage: _perPage),
        ));
      } else {
        final term = post.isNotEmpty ? post : cityName;

        // Run keyword + location in parallel; never block on cities API.
        final keywordFuture = post.isNotEmpty
            ? fetch(JobsQueryParams(search: post, perPage: _perPage))
            : Future<dynamic>.value(null);
        final locationFuture = fetch(
          JobsQueryParams(cityName: term, perPage: _perPage),
        );
        final citiesFuture = () async {
          try {
            return await LocationApi.fetchCities(
              api,
              search: term,
              perPage: 30,
            ).timeout(const Duration(seconds: 3));
          } catch (_) {
            return <CityItem>[];
          }
        }();

        final firstWave = await Future.wait<dynamic>([
          keywordFuture,
          locationFuture,
          citiesFuture,
        ]);
        if (seq != _searchSeq) return;

        final matchedCities = _rankCities(
          List<CityItem>.from(firstWave[2] as List<CityItem>? ?? const []),
          term,
        ).take(_maxCityMatches);
        final cityResponses = await Future.wait(
          matchedCities.map(
            (city) => fetch(JobsQueryParams(cityId: city.id, perPage: _perPage)),
          ),
        );
        responses
          ..add(firstWave[0])
          ..add(firstWave[1])
          ..addAll(cityResponses);
      }
      if (seq != _searchSeq) return;

      final merged = <int, JobModel>{};
      String? lastError;
      var anyOk = false;

      for (final response in responses) {
        if (JobsResponseParser.isOk(response)) {
          anyOk = true;
          for (final raw in JobsResponseParser.parseRawItems(response)) {
            if (cityChoice != null && !_matchesCity(raw, cityChoice)) continue;
            try {
              final job = JobModel.fromJson(raw);
              if (job.applicationAvailability == JobApplicationAvailability.filled) continue;
              merged.putIfAbsent(job.id, () => job);
            } catch (_) {
              // A malformed listing must not block other search results.
            }
          }
        } else if (response != null) {
          lastError = JobsResponseParser.errorMessage(response);
        }
      }

      if (anyOk) {
        results.value = merged.values.toList();
        errorMsg.value = '';
      } else {
        results.clear();
        errorMsg.value = lastError ?? 'search_failed'.tr;
      }
    } catch (e) {
      if (seq != _searchSeq) return;
      errorMsg.value = e.toString();
    } finally {
      if (seq == _searchSeq) {
        isLoading.value = false;
        _restoreQueryIfCleared(post);
      }
    }
  }

  Future<dynamic> _safeGet(ApiService api, String endpoint) async {
    try {
      return await api.getAuth(endpoint);
    } catch (_) {
      return null;
    }
  }

  /// Reject listings outside the selected city even if the API ignores city_id.
  /// A listing without an identifiable city is excluded from city-filtered search.
  static bool _matchesCity(Map<String, dynamic> job, CityItem selected) {
    int? idOf(Object? value) => int.tryParse(value?.toString() ?? '');
    final city = job['city'];
    final location = job['location'];
    final jobLocation = job['job_location'];
    final ids = [
      job['city_id'],
      job['job_city_id'],
      job['district_id'],
      if (city is Map) city['id'],
      if (location is Map) location['city_id'],
      if (jobLocation is Map) jobLocation['city_id'],
    ].map(idOf).whereType<int>().toList();
    if (ids.isNotEmpty) return ids.every((id) => id == selected.id);

    final names = [
      job['city_name'],
      job['district_name'],
      if (city is String) city,
      if (city is Map) city['name'],
      if (location is Map) location['city_name'],
      if (jobLocation is Map) jobLocation['city_name'],
    ].whereType<String>().map((name) => name.trim().toLowerCase()).toList();
    return names.isNotEmpty &&
        names.every((name) => name == selected.name.trim().toLowerCase());
  }

  /// Prefer exact / prefix city name matches over loose API hits.
  List<CityItem> _rankCities(List<CityItem> cities, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];

    int score(CityItem c) {
      final name = c.name.trim().toLowerCase();
      if (name == q) return 0;
      if (name.startsWith(q)) return 1;
      if (name.contains(q)) return 2;
      return 3;
    }

    final sorted = List<CityItem>.from(cities)
      ..sort((a, b) {
        final byScore = score(a).compareTo(score(b));
        if (byScore != 0) return byScore;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    return sorted.where((c) => score(c) <= 2).toList();
  }

  void submitSearch() {
    _debounce?.cancel();
    final query = searchCtrl.text.trim();
    final city = cityCtrl.text.trim();
    if (query.isEmpty && city.isEmpty) {
      blurSearch();
      return;
    }
    _setFieldsSilently(post: query, city: city);
    _searchFromApi(query, city: city);
    blurSearch();
  }

  /// Fill post / city (e.g. from the Home search card) and search at once.
  void searchFor({required String post, required String city}) {
    _debounce?.cancel();
    final p = post.trim();
    final c = city.trim();
    if (selectedCity.value?.name.toLowerCase() != c.toLowerCase()) {
      selectedCity.value = availableCities.firstWhereOrNull(
        (item) => item.name.toLowerCase() == c.toLowerCase(),
      );
    }
    _setFieldsSilently(post: p, city: c);
    if (!hasInput) {
      _searchSeq++;
      _resetSearchState();
      return;
    }
    _searchFromApi(p, city: c);
  }

  void _setFieldsSilently({required String post, required String city}) {
    searchCtrl.removeListener(_onEditingChanged);
    cityCtrl.removeListener(_onEditingChanged);
    if (searchCtrl.text != post) {
      searchCtrl.value = TextEditingValue(
        text: post,
        selection: TextSelection.collapsed(offset: post.length),
      );
    }
    if (cityCtrl.text != city) {
      cityCtrl.value = TextEditingValue(
        text: city,
        selection: TextSelection.collapsed(offset: city.length),
      );
    }
    searchText.value = post;
    cityText.value = city;
    searchCtrl.addListener(_onEditingChanged);
    cityCtrl.addListener(_onEditingChanged);
  }

  void blurSearch() {
    if (searchFocus.hasFocus) {
      searchFocus.unfocus();
    }
    FocusManager.instance.primaryFocus?.unfocus();
  }

  /// When Search tab is inactive, block focus so IndexedStack cannot
  /// keep the keyboard open on Profile / Nearby / other tabs.
  void setSearchTabActive(bool active, {bool requestFocus = false}) {
    searchFocus.canRequestFocus = active;
    if (!active) {
      if (searchFocus.hasFocus) searchFocus.unfocus();
      FocusManager.instance.primaryFocus?.unfocus();
      AppUtils.hideKeyboard();
      return;
    }
    if (!requestFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isClosed || !searchFocus.canRequestFocus) return;
      try {
        if (Get.isRegistered<HomeController>() &&
            Get.find<HomeController>().tabIndex.value != 1) {
          return;
        }
        searchFocus.requestFocus();
      } catch (_) {}
    });
  }

  Future<void> retryFetch() {
    final q = searchCtrl.text.trim();
    final city = cityCtrl.text.trim();
    if (!hasInput) return Future.value();
    return _searchFromApi(q, city: city);
  }

  /// Clears the post field; keeps searching by city if one is entered.
  void clearSearch() {
    _debounce?.cancel();
    _searchSeq++;
    searchCtrl.clear();
    if (!hasInput) _resetSearchState();
  }

  /// Clears the city field; keeps searching by post if one is entered.
  void clearCity() {
    _debounce?.cancel();
    _searchSeq++;
    selectedCity.value = null;
    cityCtrl.clear();
    if (!hasInput) _resetSearchState();
  }

  void _resetSearchState() {
    activeQuery.value = '';
    results.clear();
    errorMsg.value = '';
    isLoading.value = false;
  }

  /// If the TextField was wiped during rebuild/unfocus, put the submitted
  /// keyword back so the search bar still shows what was searched.
  void _restoreQueryIfCleared(String query) {
    if (query.isEmpty) return;
    if (searchCtrl.text.trim().isNotEmpty) return;
    searchCtrl.removeListener(_onEditingChanged);
    searchCtrl.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    searchText.value = query;
    searchCtrl.addListener(_onEditingChanged);
  }

  @override
  void onClose() {
    _debounce?.cancel();
    searchCtrl.removeListener(_onEditingChanged);
    cityCtrl.removeListener(_onEditingChanged);
    searchFocus.removeListener(_guardFocus);
    searchCtrl.dispose();
    cityCtrl.dispose();
    searchFocus.dispose();
    super.onClose();
  }
}
