import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'empty_state_widget.dart';
import 'common_loader.dart';

/// Rounded search field used above My Jobs tab lists.
class ListSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  const ListSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    this.focusNode,
    this.onSubmitted,
  });

  @override
  State<ListSearchBar> createState() => _ListSearchBarState();
}

class _ListSearchBarState extends State<ListSearchBar> {
  final _localFocusNode = FocusNode();
  FocusNode get _focusNode => widget.focusNode ?? _localFocusNode;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_rebuild);
    widget.controller.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(covariant ListSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _localFocusNode).removeListener(_rebuild);
      _focusNode.addListener(_rebuild);
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    _focusNode.removeListener(_rebuild);
    _localFocusNode.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focusNode.hasFocus;
    final hasText = widget.controller.text.isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
        border: Border.all(
          color: focused ? AppColors.primary : AppColors.borderLight,
          width: focused ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (focused ? AppColors.primary : Colors.black).withValues(
              alpha: focused ? 0.10 : 0.04,
            ),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            Icons.search_rounded,
            size: 20,
            color: focused ? AppColors.primary : AppColors.textHintLight,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onSubmitted ?? (_) => _focusNode.unfocus(),
              cursorColor: AppColors.primary,
              style: AppTextStyles.inputText.copyWith(
                color: AppColors.textPrimaryLight,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                hintText: widget.hint,
                hintMaxLines: 1,
                hintStyle: AppTextStyles.inputHint.copyWith(
                  color: AppColors.textHintLight,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: hasText
                ? IconButton(
                    key: const ValueKey('clear'),
                    tooltip: TKeys.clear.tr,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    splashRadius: 18,
                    icon: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.textHintLight.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                    onPressed: widget.onClear,
                  )
                : const SizedBox(key: ValueKey('none'), width: 12),
          ),
        ],
      ),
    );
  }
}

/// "N results" line shown above a filtered list.
class SearchResultsLabel extends StatelessWidget {
  final int count;
  const SearchResultsLabel({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Row(
        children: [
          Icon(
            Icons.filter_list_rounded,
            size: 16,
            color: AppColors.textSecondaryLight,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              TKeys.searchResultsCount.trParams({'count': '$count'}),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Empty state when a search has no matches (list itself is not empty).
class SearchNoResults extends StatelessWidget {
  final bool searchingMore;
  const SearchNoResults({super.key, this.searchingMore = false});

  @override
  Widget build(BuildContext context) {
    if (searchingMore) {
      return const AppLoader();
    }
    return EmptyStateWidget(
      icon: Icons.search_off_rounded,
      title: TKeys.noSearchResults.tr,
      message: TKeys.tryDifferentKeyword.tr,
    );
  }
}
