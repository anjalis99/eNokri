import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/search_jobs_controller.dart';
import '../../data/location_models.dart';
import '../../themes/app_colors.dart';
import '../../utils/app_utils.dart';
import '../../utils/seeker_scroll.dart';
import '../../widgets/browse_job_card.dart';
import '../../widgets/searchable_picker_sheet.dart';

class SearchView extends GetView<SearchJobsController> {
  final bool embedded;

  const SearchView({super.key, this.embedded = false});

  // Match the existing Seeker Home header, action, and page colors.
  static const _blue = Color(0xFF0B4F96);
  static const _orange = Color(0xFFC2500F);
  static const _background = Color(0xFFFAF8F5);
  static const _peach = Color(0xFFFDEEE4);
  static const _separator = Color(0xFFEEE7DE);

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: CustomScrollView(
            physics: SeekerScroll.physics,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(child: _buildHeader(context)),
              SliverToBoxAdapter(child: _buildActiveQueryBar()),
              Obx(_buildResultsSliver),
            ],
          ),
        ),
      ),
    );
    return embedded
        ? ColoredBox(color: _background, child: content)
        : Scaffold(backgroundColor: _background, body: content);
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: _blue,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Row(
              children: [
                if (!embedded)
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: AppUtils.safeBack,
                    icon: const BackButtonIcon(),
                    color: Colors.white,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'home_search_button'.tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'search_nearby_subtitle'.tr,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Stack(
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 42,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _blue,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x220B365E),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildKeywordField(),
                  const Divider(height: 1, color: _separator),
                  _buildCityField(context),
                  const SizedBox(height: 6),
                  FilledButton(
                    onPressed: controller.submitSearch,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: _orange,
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    child: Text('home_search_button'.tr, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeywordField() {
    return Row(
      children: [
        const Icon(Icons.search_rounded, color: _blue, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller.searchCtrl,
            focusNode: controller.searchFocus,
            autofocus: !embedded,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => controller.submitSearch(),
            style: const TextStyle(fontSize: 14, color: AppColors.textDark),
            decoration: InputDecoration(
              hint: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  'search_keyword_placeholder'.tr,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textLabel,
                  ),
                ),
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        Obx(() => controller.searchText.value.isEmpty
            ? const SizedBox.shrink()
            : IconButton(
                tooltip: 'clear'.tr,
                onPressed: controller.clearSearch,
                icon: const Icon(Icons.close, size: 18),
              )),
      ],
    );
  }

  Widget _buildCityField(BuildContext context) {
    return Obx(() {
      final city = controller.selectedCity.value?.name ?? controller.cityText.value;
      return Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => _openCityPicker(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(vertical: 10),
                foregroundColor: AppColors.textDark,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 20, color: _orange),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(city.isEmpty ? 'select_city'.tr : city),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textLabel, size: 20),
                ],
              ),
            ),
          ),
          if (city.isNotEmpty)
            IconButton(
              tooltip: 'clear'.tr,
              onPressed: controller.clearCity,
              icon: const Icon(Icons.close, size: 18),
            ),
        ],
      );
    });
  }

  Future<void> _openCityPicker(BuildContext context) async {
    controller.blurSearch();
    await controller.loadCities();
    if (!context.mounted) return;
    final city = await showSearchablePickerSheet<CityItem>(
      context: context,
      title: 'select_city'.tr,
      items: controller.availableCities.toList(),
      labelOf: (city) => city.name,
      searchHint: 'search_city_hint'.tr,
      emptyText: 'no_city_found'.tr,
      onSearch: (query) => query.trim().isEmpty
          ? Future.value(controller.availableCities.toList())
          : controller.searchCities(query),
    );
    if (city != null && context.mounted) controller.selectCity(city);
  }

  Widget _buildActiveQueryBar() {
    return Obx(() {
      final query = controller.activeQuery.value.trim();
      if (query.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
        child: Text(
          query,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
      );
    });
  }

  Widget _buildResultsSliver() {
    final loading = controller.isLoading.value;
    final error = controller.errorMsg.value;
    final query = controller.activeQuery.value;
    final hasInput = controller.hasInput;

    if (loading || (error.isEmpty && hasInput && query.isEmpty)) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (error.isNotEmpty) {
      return _buildMessage(
        icon: Icons.wifi_off_rounded,
        title: 'jobs_load_failed'.tr,
        subtitle: 'search_failed'.tr,
        action: OutlinedButton.icon(
          onPressed: controller.retryFetch,
          icon: const Icon(Icons.refresh),
          label: Text('retry_fetch'.tr),
        ),
      );
    }
    if (!hasInput && query.isEmpty) {
      return _buildMessage(
        icon: Icons.search_rounded,
        title: 'search_start_title'.tr,
        subtitle: 'search_start_subtitle'.tr,
      );
    }
    final jobs = controller.results.toList(growable: false);
    if (jobs.isEmpty) {
      return _buildMessage(
        icon: Icons.work_outline,
        title: controller.selectedCity.value == null
            ? 'search_no_jobs'.tr
            : 'no_jobs_available_in_city'.tr,
        subtitle: 'check_back_later'.tr,
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      sliver: SliverList.separated(
        itemCount: jobs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => BrowseJobCard(job: jobs[index]),
      ),
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 33,
                backgroundColor: _peach,
                child: Icon(icon, color: _orange, size: 29),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.textLabel),
              ),
              if (action != null) ...[const SizedBox(height: 12), action],
            ],
          ),
        ),
      ),
    );
  }
}
