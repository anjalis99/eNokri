import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../repositories/location_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'common_loader.dart';
import 'employer_picker_body.dart';

class CityLocalityPickerController {
  final _repo = LocationRepository();

  final cities = <Map<String, dynamic>>[].obs;
  final localities = <Map<String, dynamic>>[].obs;
  final selectedCity = Rxn<Map<String, dynamic>>();
  final selectedLocality = Rxn<Map<String, dynamic>>();
  final isLoadingCities = false.obs;
  final isLoadingLocalities = false.obs;
  final showValidation = false.obs;

  int? _preselectCityId;
  int? _preselectLocalityId;
  String? _preselectLocalityName;
  String? _preselectCityName;
  int _localitiesLoadGen = 0;

  /// Load cities and autofill city + tehsil when ids/names are provided (edit flows).
  Future<void> initialize({
    int? cityId,
    int? localityId,
    String? localityName,
    String? cityName,
  }) async {
    _preselectCityId = cityId;
    _preselectLocalityId = localityId;
    _preselectLocalityName = localityName?.trim();
    _preselectCityName = cityName?.trim();
    selectedCity.value = null;
    selectedLocality.value = null;
    localities.clear();
    await ensureCitiesLoaded();
    await _applyPreselection();
  }

  Future<void> _applyPreselection() async {
    if (_preselectCityId == null &&
        (_preselectCityName == null || _preselectCityName!.isEmpty)) {
      return;
    }

    var match = _preselectCityId != null
        ? cities.firstWhereOrNull(
            (c) =>
                c['id']?.toString() == _preselectCityId.toString() ||
                c['city_id']?.toString() == _preselectCityId.toString(),
          )
        : null;

    match ??= (_preselectCityName != null && _preselectCityName!.isNotEmpty)
        ? cities.firstWhereOrNull((c) {
            final name = (c['name'] ?? c['title'] ?? c['label'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            return name == _preselectCityName!.toLowerCase();
          })
        : null;

    final resolvedCityId =
        _preselectCityId ?? _toInt(match?['id']) ?? _toInt(match?['city_id']);

    // City missing from master list — still allow tehsil load + visible autofill.
    match ??= resolvedCityId != null
        ? {
            'id': resolvedCityId,
            'name':
                (_preselectCityName != null && _preselectCityName!.isNotEmpty)
                ? _preselectCityName!
                : 'City #$resolvedCityId',
          }
        : null;

    if (match == null || resolvedCityId == null) return;

    selectedCity.value = Map<String, dynamic>.from(match);
    await _loadLocalities(
      resolvedCityId,
      _preselectLocalityId,
      localityName: _preselectLocalityName,
    );
  }

  Future<bool> ensureCitiesLoaded({void Function(String)? onError}) async {
    if (cities.isNotEmpty) return true;
    if (isLoadingCities.value) {
      await _waitWhile(() => isLoadingCities.value);
      return cities.isNotEmpty;
    }

    isLoadingCities.value = true;
    try {
      final list = await _repo.getAllCities();
      cities.assignAll(list);
      if (list.isEmpty) {
        onError?.call(TKeys.noCitiesAvailable.tr);
        return false;
      }
      return true;
    } catch (e) {
      onError?.call(TKeys.failedToLoadCities.tr);
      return false;
    } finally {
      isLoadingCities.value = false;
    }
  }

  Future<bool> ensureLocalitiesLoaded({void Function(String)? onError}) async {
    final city = selectedCity.value;
    if (city == null) {
      onError?.call(TKeys.selectCityFirst.tr);
      return false;
    }
    if (isLoadingLocalities.value) {
      await _waitWhile(() => isLoadingLocalities.value);
      return true;
    }
    if (localities.isNotEmpty) return true;
    final id = _toInt(city['id']) ?? _toInt(city['city_id']);
    if (id == null) return false;
    await _loadLocalities(id, null, onError: onError, keepSelection: true);
    return true;
  }

  /// Open-tehsil helper: wait if loading, else fetch without wiping autofill.
  Future<void> prepareLocalitiesForPicker({
    void Function(String)? onError,
  }) async {
    final city = selectedCity.value;
    if (city == null) {
      onError?.call(TKeys.selectCityFirst.tr);
      return;
    }
    if (isLoadingLocalities.value) {
      await _waitWhile(() => isLoadingLocalities.value);
    }
    if (localities.isNotEmpty) return;
    final id = _toInt(city['id']) ?? _toInt(city['city_id']);
    if (id == null) {
      onError?.call(TKeys.failedToLoadLocalities.tr);
      return;
    }
    await _loadLocalities(
      id,
      localityId,
      localityName: locationNameOf(selectedLocality.value),
      onError: onError,
      keepSelection: true,
    );
  }

  Future<bool> _loadLocalities(
    int cityId,
    int? localityId, {
    String? localityName,
    void Function(String)? onError,
    bool keepSelection = false,
  }) async {
    final gen = ++_localitiesLoadGen;
    final previousSelection = keepSelection ? selectedLocality.value : null;

    isLoadingLocalities.value = true;
    localities.clear();
    if (!keepSelection) {
      selectedLocality.value = null;
    }
    try {
      var list = await _repo.getLocalities(cityId.toString());
      if (gen != _localitiesLoadGen) return false;

      localities.assignAll(list);

      var match = _findLocalityMatch(
        list,
        localityId: localityId,
        localityName: localityName,
      );

      // If id missed the first page, or we only have a name, search API.
      if (match == null &&
          ((localityName != null && localityName.trim().isNotEmpty) ||
              localityId != null)) {
        final searchTerm =
            (localityName != null && localityName.trim().isNotEmpty)
            ? localityName.trim()
            : localityId?.toString();
        if (searchTerm != null) {
          final searched = await _repo.getLocalities(
            cityId.toString(),
            search: searchTerm,
          );
          if (gen != _localitiesLoadGen) return false;
          if (searched.isNotEmpty) {
            final existingIds = list.map((e) => e['id']?.toString()).toSet();
            for (final item in searched) {
              final id = item['id']?.toString();
              if (id != null && !existingIds.contains(id)) {
                list = [...list, item];
              }
            }
            localities.assignAll(list);
            match = _findLocalityMatch(
              list,
              localityId: localityId,
              localityName: localityName,
            );
          }
        }
      }

      if (gen != _localitiesLoadGen) return false;

      if (match != null) {
        selectedLocality.value = match;
      } else if (localityId != null) {
        // Keep saved tehsil id; label resolves after user opens picker / reload.
        final name = (localityName ?? '').trim();
        selectedLocality.value = {
          'id': localityId,
          'name': name.isNotEmpty ? name : 'Locality #$localityId',
          if (name.isNotEmpty) 'label': name,
          'type': 'tehsil',
        };
      } else if (localityName != null && localityName.trim().isNotEmpty) {
        // Profile autofill: show saved tehsil name even when id is missing.
        final name = localityName.trim();
        selectedLocality.value = {
          'name': name,
          'label': name,
          'type': 'tehsil',
        };
      } else if (keepSelection && previousSelection != null) {
        selectedLocality.value = previousSelection;
      }
      // Never invent tehsil from free-text Job Location that is not in master list.
      return true;
    } catch (e) {
      if (gen == _localitiesLoadGen) {
        if (keepSelection && previousSelection != null) {
          selectedLocality.value = previousSelection;
        }
        onError?.call(TKeys.failedToLoadLocalities.tr);
      }
      return false;
    } finally {
      if (gen == _localitiesLoadGen) {
        isLoadingLocalities.value = false;
      }
    }
  }

  Map<String, dynamic>? _findLocalityMatch(
    List<Map<String, dynamic>> list, {
    int? localityId,
    String? localityName,
  }) {
    if (localityId != null) {
      final byId = list.firstWhereOrNull(
        (l) =>
            l['id']?.toString() == localityId.toString() ||
            l['locality_id']?.toString() == localityId.toString() ||
            l['tehsil_id']?.toString() == localityId.toString() ||
            l['village_id']?.toString() == localityId.toString(),
      );
      if (byId != null) return byId;
    }
    final name = localityName?.trim().toLowerCase();
    if (name == null || name.isEmpty) return null;
    final normalizedWanted = _normalizeLocalityName(name);
    return list.firstWhereOrNull((l) {
      final candidates = [
        l['name'],
        l['label'],
        l['title'],
        localityDisplayLabel(l),
      ];
      return candidates.any((v) {
        if (v == null) return false;
        final text = v.toString().trim().toLowerCase();
        if (text.isEmpty) return false;
        return text == name || _normalizeLocalityName(text) == normalizedWanted;
      });
    });
  }

  String _normalizeLocalityName(String raw) {
    return raw
        .trim()
        .toLowerCase()
        .replaceAll(
          RegExp(r'\s*\((tehsil|village|locality)\)\s*', caseSensitive: false),
          '',
        )
        .trim();
  }

  /// Sets city immediately; tehsil list loads in background (smooth UI).
  Future<void> onCitySelected(Map<String, dynamic> city) async {
    selectedCity.value = Map<String, dynamic>.from(city);
    selectedLocality.value = null;
    localities.clear();
    final id = _toInt(city['id']) ?? _toInt(city['city_id']);
    if (id == null) return;
    await _loadLocalities(id, null);
  }

  /// Always reload localities for the currently selected city.
  Future<bool> reloadLocalitiesForSelectedCity({
    void Function(String)? onError,
  }) async {
    final city = selectedCity.value;
    if (city == null) {
      onError?.call(TKeys.selectCityFirst.tr);
      return false;
    }
    final id = _toInt(city['id']) ?? _toInt(city['city_id']);
    if (id == null) {
      onError?.call(TKeys.failedToLoadLocalities.tr);
      return false;
    }
    return _loadLocalities(
      id,
      localityId,
      localityName: locationNameOf(selectedLocality.value),
      onError: onError,
      keepSelection: true,
    );
  }

  void onLocalitySelected(Map<String, dynamic> locality) {
    selectedLocality.value = Map<String, dynamic>.from(locality);
  }

  int? get cityId =>
      _toInt(selectedCity.value?['id']) ??
      _toInt(selectedCity.value?['city_id']);
  int? get localityId =>
      _toInt(selectedLocality.value?['id']) ??
      _toInt(selectedLocality.value?['locality_id']) ??
      _toInt(selectedLocality.value?['tehsil_id']) ??
      _toInt(selectedLocality.value?['village_id']);

  /// API expects `tehsil` or `village` from the selected locality.
  String? get localityType {
    final raw = selectedLocality.value?['type']
        ?.toString()
        .trim()
        .toLowerCase();
    if (raw == null || raw.isEmpty) return 'tehsil';
    if (raw.contains('village')) return 'village';
    if (raw.contains('tehsil')) return 'tehsil';
    return raw;
  }

  bool validateAll() {
    showValidation.value = true;
    return selectedCity.value != null && selectedLocality.value != null;
  }

  /// Never hang forever if a loading flag gets stuck.
  Future<void> _waitWhile(
    bool Function() condition, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final end = DateTime.now().add(timeout);
    while (condition()) {
      if (DateTime.now().isAfter(end)) {
        isLoadingCities.value = false;
        isLoadingLocalities.value = false;
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is Map) {
      return _toInt(
        value['id'] ??
            value['city_id'] ??
            value['locality_id'] ??
            value['tehsil_id'] ??
            value['village_id'],
      );
    }
    return int.tryParse(value.toString().trim());
  }
}

String localityDisplayLabel(Map<String, dynamic> item) {
  final label = item['label']?.toString().trim();
  if (label != null && label.isNotEmpty) return label;
  final name = (item['name'] ?? item['title'] ?? item['tehsil_name'] ?? '')
      .toString()
      .trim();
  final type = (item['type'] ?? '').toString().trim();
  if (name.isEmpty) return '';
  if (type.isEmpty) return name;
  return '$name ($type)';
}

class CityLocalityPickerFields extends StatelessWidget {
  final CityLocalityPickerController picker;
  final void Function(String message)? onError;

  const CityLocalityPickerFields({
    super.key,
    required this.picker,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
        final city = _buildCityField(context);
        final locality = _buildLocalityField(context);
        if (constraints.maxWidth < (largeText ? 480 : 320)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [city, locality],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: city),
            Expanded(child: locality),
          ],
        );
      },
    );
  }

  Widget _buildCityField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(TKeys.city.tr, style: AppTextStyles.inputLabel),
        SizedBox(height: 6.h),
        Obx(
          () => _DropdownField(
            hint: TKeys.selectCity.tr,
            value: picker.selectedCity.value?['name']?.toString(),
            isLoading: picker.isLoadingCities.value,
            onTap: () => _openCityPicker(context),
          ),
        ),
        Obx(
          () => picker.showValidation.value && picker.selectedCity.value == null
              ? _validationText(TKeys.cityRequired.tr)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildLocalityField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(TKeys.tehsil.tr, style: AppTextStyles.inputLabel),
        SizedBox(height: 6.h),
        Obx(
          () => _DropdownField(
            hint: TKeys.selectTehsil.tr,
            value: picker.selectedLocality.value != null
                ? localityDisplayLabel(picker.selectedLocality.value!)
                : null,
            isLoading:
                picker.isLoadingLocalities.value &&
                picker.selectedLocality.value == null,
            enabled: picker.selectedCity.value != null,
            onTap: () => _openLocalityPicker(context),
          ),
        ),
        Obx(
          () =>
              picker.showValidation.value &&
                  picker.selectedLocality.value == null
              ? _validationText(TKeys.tehsilRequired.tr)
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Future<void> _openCityPicker(BuildContext context) async {
    try {
      final loaded = await picker.ensureCitiesLoaded(onError: onError);
      if (!loaded) return;
      final navContext = Get.context ?? context;
      if (!navContext.mounted) return;
      await _showSearchSheet(
        navContext,
        title: TKeys.selectCityTitle.tr,
        items: List<Map<String, dynamic>>.from(picker.cities),
        displayLabel: (c) => c['name']?.toString() ?? '',
        // Pop sheet first, then load tehsils — keeps UI smooth.
        closeBeforeAwait: true,
        onSelected: (city) => picker.onCitySelected(city),
      );
    } catch (_) {
      onError?.call(TKeys.failedToLoadCities.tr);
    }
  }

  Future<void> _openLocalityPicker(BuildContext context) async {
    if (picker.selectedCity.value == null) {
      onError?.call(TKeys.selectCityFirst.tr);
      return;
    }
    final navContext = Get.context ?? context;
    if (!navContext.mounted) return;

    try {
      // Kick off / wait for list without clearing autofill.
      final loadFuture = picker.prepareLocalitiesForPicker(onError: onError);

      await showModalBottomSheet<void>(
        context: navContext,
        isScrollControlled: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 560),
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.sheetRadius),
          ),
        ),
        builder: (sheetContext) {
          return _ReactiveLocalitySearchSheet(
            title: TKeys.selectTehsilTitle.tr,
            picker: picker,
            onSelected: (item) async {
              picker.onLocalitySelected(item);
              if (sheetContext.mounted) {
                Navigator.pop(sheetContext);
              }
            },
          );
        },
      );
      await loadFuture;
    } catch (_) {
      onError?.call(TKeys.failedToLoadLocalities.tr);
    }
  }

  Future<void> _showSearchSheet(
    BuildContext context, {
    required String title,
    required List<Map<String, dynamic>> items,
    required String Function(Map<String, dynamic>) displayLabel,
    required Future<void> Function(Map<String, dynamic>) onSelected,
    bool closeBeforeAwait = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.sheetRadius),
        ),
      ),
      builder: (sheetContext) {
        return _LocationSearchSheet(
          title: title,
          items: items,
          displayLabel: displayLabel,
          onSelected: (item) async {
            if (closeBeforeAwait) {
              // Run sync selection (city set) then close — load continues after.
              final future = onSelected(item);
              if (sheetContext.mounted) {
                Navigator.pop(sheetContext);
              }
              await future;
              return;
            }
            await onSelected(item);
            if (sheetContext.mounted) {
              Navigator.pop(sheetContext);
            }
          },
        );
      },
    );
  }

  Widget _validationText(String message) {
    return Padding(
      padding: EdgeInsets.only(top: 4.h),
      child: Text(
        message,
        style: TextStyle(fontSize: 11.sp, color: AppColors.error),
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String hint;
  final String? value;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onTap;

  const _DropdownField({
    required this.hint,
    this.value,
    this.isLoading = false,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Keep tappable even while spinner shows — never hard-lock the field.
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
          border: Border.all(color: AppColors.borderLight, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value ?? hint,
                style: AppTextStyles.inputText.copyWith(
                  color: value != null
                      ? AppColors.textPrimaryLight
                      : AppColors.textHintLight,
                ),
              ),
            ),
            if (isLoading)
              SizedBox(
                width: 16.w,
                height: 16.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: AppColors.primary,
                ),
              )
            else
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20.sp,
                color: AppColors.textSecondaryLight,
              ),
          ],
        ),
      ),
    );
  }
}

class _ReactiveLocalitySearchSheet extends StatefulWidget {
  final String title;
  final CityLocalityPickerController picker;
  final Future<void> Function(Map<String, dynamic>) onSelected;

  const _ReactiveLocalitySearchSheet({
    required this.title,
    required this.picker,
    required this.onSelected,
  });

  @override
  State<_ReactiveLocalitySearchSheet> createState() =>
      _ReactiveLocalitySearchSheetState();
}

class _ReactiveLocalitySearchSheetState
    extends State<_ReactiveLocalitySearchSheet> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(() {
      final q = _ctrl.text.trim().toLowerCase();
      if (q != _query) {
        setState(() => _query = q);
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> items) {
    if (_query.isEmpty) return items;
    return items
        .where((e) => localityDisplayLabel(e).toLowerCase().contains(_query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return EmployerPickerBody(
      title: widget.title,
      search: TextField(
        controller: _ctrl,
        autofocus: true,
        style: AppTextStyles.inputText,
        decoration: employerPickerSearchDecoration(TKeys.searchPlaceholder.tr),
      ),
      results: Obx(() {
        final loading = widget.picker.isLoadingLocalities.value;
        final items = widget.picker.localities.toList();
        if (loading && items.isEmpty) {
          return const SliverToBoxAdapter(
            child: Padding(padding: EdgeInsets.all(24), child: AppLoader()),
          );
        }
        return _locationResults(
          _filtered(items),
          displayLabel: localityDisplayLabel,
          emptyLabel: items.isEmpty
              ? TKeys.noLocalitiesAvailable.tr
              : TKeys.noResultsFound.tr,
          onSelected: widget.onSelected,
        );
      }),
    );
  }
}

class _LocationSearchSheet extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> items;
  final String Function(Map<String, dynamic>) displayLabel;
  final Future<void> Function(Map<String, dynamic>) onSelected;

  const _LocationSearchSheet({
    required this.title,
    required this.items,
    required this.displayLabel,
    required this.onSelected,
  });

  @override
  State<_LocationSearchSheet> createState() => _LocationSearchSheetState();
}

class _LocationSearchSheetState extends State<_LocationSearchSheet> {
  final _ctrl = TextEditingController();
  late List<Map<String, dynamic>> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = List.from(widget.items);
    _ctrl.addListener(_filter);
  }

  void _filter() {
    final q = _ctrl.text.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filtered = List.from(widget.items);
        return;
      }
      _filtered = widget.items
          .where((e) => widget.displayLabel(e).toLowerCase().contains(q))
          .toList();
    });
  }

  @override
  void dispose() {
    _ctrl.removeListener(_filter);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EmployerPickerBody(
      title: widget.title,
      search: TextField(
        controller: _ctrl,
        autofocus: true,
        style: AppTextStyles.inputText,
        decoration: employerPickerSearchDecoration(TKeys.searchPlaceholder.tr),
      ),
      results: _locationResults(
        _filtered,
        displayLabel: widget.displayLabel,
        emptyLabel: widget.items.isEmpty
            ? TKeys.noOptionsAvailable.tr
            : TKeys.noResultsFound.tr,
        onSelected: widget.onSelected,
      ),
    );
  }
}

Widget _locationResults(
  List<Map<String, dynamic>> items, {
  required String Function(Map<String, dynamic>) displayLabel,
  required String emptyLabel,
  required Future<void> Function(Map<String, dynamic>) onSelected,
}) {
  if (items.isEmpty) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          emptyLabel,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondaryLight,
          ),
        ),
      ),
    );
  }

  return SliverList.builder(
    itemCount: items.length,
    itemBuilder: (_, index) {
      final item = items[index];
      return ListTile(
        minTileHeight: AppSizes.touchTarget,
        title: Text(displayLabel(item), style: AppTextStyles.bodyMedium),
        onTap: () => onSelected(item),
      );
    },
  );
}

int? parseLocationId(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is Map) {
    return parseLocationId(
      value['id'] ??
          value['city_id'] ??
          value['locality_id'] ??
          value['tehsil_id'] ??
          value['village_id'],
    );
  }
  return int.tryParse(value.toString().trim());
}

/// Readable location name from API field (Map / String). Skips pure numeric IDs.
String? locationNameOf(dynamic value) {
  if (value == null) return null;
  if (value is Map) {
    final name = value['name'] ?? value['label'] ?? value['title'];
    final text = name?.toString().trim();
    return (text != null && text.isNotEmpty) ? text : null;
  }
  if (value is String) {
    final text = value.trim();
    if (text.isEmpty || int.tryParse(text) != null) return null;
    return text;
  }
  return null;
}
