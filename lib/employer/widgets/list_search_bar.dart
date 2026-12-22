import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../localization/translation_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'empty_state_widget.dart';

/// Rounded search field used above My Jobs tab lists.
class ListSearchBar extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const ListSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<ListSearchBar> createState() => _ListSearchBarState();
}

class _ListSearchBarState extends State<ListSearchBar> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_rebuild);
    widget.controller.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(covariant ListSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_rebuild);
      widget.controller.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    _focusNode.dispose();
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
      height: 46.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: focused ? AppColors.primary : AppColors.borderLight,
          width: focused ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: (focused ? AppColors.primary : Colors.black)
                .withValues(alpha: focused ? 0.10 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(width: 12.w),
          Icon(
            Icons.search_rounded,
            size: 20.sp,
            color: focused ? AppColors.primary : AppColors.textHintLight,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _focusNode.unfocus(),
              cursorColor: AppColors.primary,
              style: AppTextStyles.inputText.copyWith(
                color: AppColors.textPrimaryLight,
                height: 1.3,
              ),
              decoration: InputDecoration(
                isDense: true,
                filled: false,
                hintText: widget.hint,
                hintMaxLines: 1,
                hintStyle: AppTextStyles.inputHint.copyWith(
                  color: AppColors.textHintLight,
                  fontSize: 13.sp,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12.h),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: hasText
                ? IconButton(
                    key: const ValueKey('clear'),
                    splashRadius: 18,
                    icon: Container(
                      width: 22.w,
                      height: 22.w,
                      decoration: BoxDecoration(
                        color: AppColors.textHintLight.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14.sp,
                        color: AppColors.textSecondaryLight,
                      ),
                    ),
                    onPressed: widget.onClear,
                  )
                : SizedBox(key: const ValueKey('none'), width: 12.w),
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
      padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 10.h),
      child: Row(
        children: [
          Icon(
            Icons.filter_list_rounded,
            size: 16.sp,
            color: AppColors.textSecondaryLight,
          ),
          SizedBox(width: 6.w),
          Text(
            TKeys.searchResultsCount.trParams({'count': '$count'}),
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textSecondaryLight,
              fontWeight: FontWeight.w600,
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
      return const Center(child: CircularProgressIndicator());
    }
    return EmptyStateWidget(
      icon: Icons.search_off_rounded,
      title: TKeys.noSearchResults.tr,
      message: TKeys.tryDifferentKeyword.tr,
    );
  }
}
