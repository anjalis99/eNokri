import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/api_config.dart';
import '../data/api_service.dart';
import '../data/job_filters_options.dart';
import '../data/jobs_query_params.dart';
import '../data/location_models.dart';
import '../themes/app_colors.dart';
import 'searchable_picker_sheet.dart';

class JobFilterResult {
  final int? cityId;
  final int? localityId;
  final String? localityType;
  final int? minSalary;
  final int? maxSalary;
  final String? jobType;

  const JobFilterResult({
    this.cityId,
    this.localityId,
    this.localityType,
    this.minSalary,
    this.maxSalary,
    this.jobType,
  });

  bool get isEmpty =>
      cityId == null &&
      localityId == null &&
      minSalary == null &&
      maxSalary == null &&
      (jobType == null || jobType!.isEmpty);

  JobsQueryParams toQueryParams({int page = 1, int perPage = 20}) {
    return JobsQueryParams(
      cityId: cityId,
      localityId: localityId,
      localityType: localityId == null ? null : localityType,
      minSalary: minSalary,
      maxSalary: maxSalary,
      jobType: jobType,
      page: page,
      perPage: perPage,
    );
  }
}

/// All Jobs filter — cities from GET /cities?all=1, localities by city_id.
class JobFilterSheet extends StatefulWidget {
  final JobFilterResult? initial;

  const JobFilterSheet({super.key, this.initial});

  static Future<JobFilterResult?> show({JobFilterResult? initial}) {
    return Get.bottomSheet<JobFilterResult>(
      JobFilterSheet(initial: initial),
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  @override
  State<JobFilterSheet> createState() => _JobFilterSheetState();
}

class _JobFilterSheetState extends State<JobFilterSheet> {
  final _minSalaryCtrl = TextEditingController();
  final _maxSalaryCtrl = TextEditingController();
  final _api = ApiService();

  bool _loadingOptions = true;
  bool _loadingLocalities = false;
  CityItem? _selectedCity;
  LocalityItem? _selectedLocality;
  List<CityItem> _cities = [];
  List<LocalityItem> _localities = [];
  List<FilterJobType> _jobTypes = [];
  String? _selectedJobType;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    if (init?.minSalary != null) {
      _minSalaryCtrl.text = init!.minSalary.toString();
    }
    if (init?.maxSalary != null) {
      _maxSalaryCtrl.text = init!.maxSalary.toString();
    }
    _selectedJobType = init?.jobType;
    _bootstrap(init?.cityId, init?.localityId);
  }

  @override
  void dispose() {
    _minSalaryCtrl.dispose();
    _maxSalaryCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap(int? preselectCityId, int? preselectLocalityId) async {
    setState(() => _loadingOptions = true);
    try {
      final results = await Future.wait([
        LocationApi.fetchCities(_api),
        _fetchJobTypes(),
      ]);
      _cities = results[0] as List<CityItem>;
      _jobTypes = results[1] as List<FilterJobType>;

      if (preselectCityId != null) {
        for (final c in _cities) {
          if (c.id == preselectCityId) {
            _selectedCity = c;
            break;
          }
        }
        if (_selectedCity != null) {
          await _loadLocalities(
            _selectedCity!.id,
            preselectLocalityId: preselectLocalityId,
          );
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingOptions = false);
    }
  }

  Future<List<FilterJobType>> _fetchJobTypes() async {
    final res = await _api.getAuth(ApiConfig.jobFiltersOptionsEndpoint);
    if (res['success'] == true) {
      final data = res['data'] as Map<String, dynamic>? ?? {};
      return JobFiltersOptions.fromJson(data).jobTypes;
    }
    return const [];
  }

  Future<void> _loadLocalities(
    int cityId, {
    int? preselectLocalityId,
  }) async {
    setState(() => _loadingLocalities = true);
    try {
      _localities = await LocationApi.fetchLocalities(_api, cityId);
      _selectedLocality = null;
      if (preselectLocalityId != null) {
        for (final l in _localities) {
          if (l.id == preselectLocalityId) {
            _selectedLocality = l;
            break;
          }
        }
      }
    } catch (_) {
      _localities = [];
      _selectedLocality = null;
    } finally {
      if (mounted) setState(() => _loadingLocalities = false);
    }
  }

  Future<List<CityItem>> _searchCities(String query) {
    return LocationApi.fetchCities(_api, search: query);
  }

  Future<List<LocalityItem>> _searchLocalities(String query) async {
    final cityId = _selectedCity?.id;
    if (cityId == null || cityId <= 0) return [];
    return LocationApi.fetchLocalities(_api, cityId, search: query);
  }

  void _clearAll() {
    setState(() {
      _selectedCity = null;
      _selectedLocality = null;
      _localities = [];
      _selectedJobType = null;
      _minSalaryCtrl.clear();
      _maxSalaryCtrl.clear();
    });
    Get.back(result: const JobFilterResult());
  }

  void _apply() {
    final min = int.tryParse(_minSalaryCtrl.text.trim());
    final max = int.tryParse(_maxSalaryCtrl.text.trim());
    if (min != null && max != null && min > max) {
      Get.snackbar(
        'apply_filter'.tr,
        'min_salary_greater_than_max'.tr,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    Get.back(
      result: JobFilterResult(
        cityId: _selectedCity?.id,
        localityId: _selectedLocality?.id,
        localityType: _selectedLocality?.apiType,
        minSalary: min,
        maxSalary: max,
        jobType: _selectedJobType,
      ),
    );
  }

  Future<void> _openCityPicker(BuildContext context) async {
    if (_loadingOptions) return;
    final picked = await showSearchablePickerSheet<CityItem>(
      context: context,
      title: 'select_city'.tr,
      items: List<CityItem>.from(_cities),
      labelOf: (c) => c.name,
      searchHint: 'search_city_hint'.tr,
      emptyText: 'no_city_found'.tr,
      onSearch: _searchCities,
    );
    if (picked != null) {
      setState(() {
        _selectedCity = picked;
        _selectedLocality = null;
        _localities = [];
      });
      await _loadLocalities(picked.id);
    }
  }

  Future<void> _openLocalityPicker(BuildContext context) async {
    if (_selectedCity == null || _loadingLocalities) return;
    final picked = await showSearchablePickerSheet<LocalityItem>(
      context: context,
      title: 'select_locality'.tr,
      items: List<LocalityItem>.from(_localities),
      labelOf: (l) => l.label,
      isLoading: _loadingLocalities,
      searchHint: 'search_locality_hint'.tr,
      emptyText: 'no_locality_found'.tr,
      onSearch: _searchLocalities,
    );
    if (picked != null) setState(() => _selectedLocality = picked);
  }

  List<FilterJobType> get _jobTypeOptions {
    // A category may only have listings for one of the two standard types.
    final options = {
      'full_time': const FilterJobType(value: 'full_time', label: 'Full Time'),
      'part_time': const FilterJobType(value: 'part_time', label: 'Part Time'),
    };
    for (final type in _jobTypes) {
      final key = type.value.trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
      options[key] = type;
    }
    return options.values.toList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20,
          right: 20,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'apply_filter'.tr,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (_loadingOptions)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else ...[
                Text(
                  'city'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textLabel,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => _openCityPicker(context),
                  child: _locationPickerBox(
                    label: _selectedCity?.name ?? 'search_city_hint'.tr,
                    hasValue: _selectedCity != null,
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  'locality'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textLabel,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _selectedCity != null
                      ? () => _openLocalityPicker(context)
                      : null,
                  child: Opacity(
                    opacity: _selectedCity != null ? 1 : 0.5,
                    child: _locationPickerBox(
                      label: _selectedLocality?.label ??
                          (_selectedCity != null
                              ? 'select_locality'.tr
                              : 'select_city_first'.tr),
                      hasValue: _selectedLocality != null,
                      isLoading: _loadingLocalities,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'expected_min_salary'.tr,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _FilterInputField(
                            controller: _minSalaryCtrl,
                            hint: 'enter_hint'.tr,
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'expected_max_salary'.tr,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _FilterInputField(
                            controller: _maxSalaryCtrl,
                            hint: 'enter_hint'.tr,
                            keyboardType: TextInputType.number,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Text(
                  'job_type'.tr,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 8),
                _buildJobTypeRow(),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _clearAll,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'clear_filter'.tr,
                          style: const TextStyle(color: AppColors.textDark),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _apply,
                        child: Text(
                          'apply_filter'.tr,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _locationPickerBox({
    required String label,
    required bool hasValue,
    bool isLoading = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.inputBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 18, color: AppColors.textGray),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: hasValue ? AppColors.textDark : AppColors.textGray,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isLoading)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            const Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: AppColors.textGray,
            ),
        ],
      ),
    );
  }

  Widget _buildJobTypeRow() {
    final types = _jobTypeOptions;
    if (types.length <= 2) {
      return Row(
        children: [
          for (var i = 0; i < types.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: _JobTypeToggle(
                label: _jobTypeLabel(types[i]),
                value: types[i].value,
                selected: _selectedJobType,
                onTap: (v) => setState(
                  () =>
                      _selectedJobType = _selectedJobType == v ? null : v,
                ),
              ),
            ),
          ],
        ],
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: types.map((t) {
        final isSelected = _selectedJobType == t.value;
        return GestureDetector(
          onTap: () => setState(
            () => _selectedJobType = isSelected ? null : t.value,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFF3F7FF) : Colors.transparent,
              border: Border.all(
                color: isSelected ? AppColors.primary : Colors.grey.shade200,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _jobTypeLabel(t),
              style: TextStyle(
                color: isSelected ? AppColors.primary : Colors.grey,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _jobTypeLabel(FilterJobType t) {
    if (t.value == 'full_time') return 'full_time'.tr;
    if (t.value == 'part_time') return 'part_time'.tr;
    return t.label;
  }
}

class _FilterInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;

  const _FilterInputField({
    required this.controller,
    required this.hint,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          isDense: true,
        ),
      ),
    );
  }
}

class _JobTypeToggle extends StatelessWidget {
  final String label;
  final String value;
  final String? selected;
  final void Function(String) onTap;

  const _JobTypeToggle({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF3F7FF) : Colors.transparent,
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.grey.shade200,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primary : Colors.grey,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
