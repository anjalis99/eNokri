import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// One scroll view lets the picker header, search field and results all remain
/// reachable in short viewports and when the keyboard is visible.
class EmployerPickerBody extends StatelessWidget {
  final String title;
  final Widget? action;
  final Widget search;
  final Widget results;

  const EmployerPickerBody({
    super.key,
    required this.title,
    this.action,
    required this.search,
    required this.results,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.72,
          ),
          child: CustomScrollView(
            primary: false,
            shrinkWrap: true,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 32,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.borderLight,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(title, style: AppTextStyles.heading3),
                            ),
                          ),
                          if (action != null) ...[
                            const SizedBox(width: 8),
                            Flexible(child: action!),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      search,
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.homeGutter,
                  0,
                  AppSizes.homeGutter,
                  12,
                ),
                sliver: results,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration employerPickerSearchDecoration(String hint) {
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppSizes.fieldRadius),
    borderSide: BorderSide(color: color),
  );

  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.inputHint.copyWith(color: AppColors.textHintLight),
    prefixIcon: const Icon(Icons.search_rounded, size: 20),
    filled: true,
    fillColor: AppColors.surfaceLight,
    border: border(AppColors.borderLight),
    enabledBorder: border(AppColors.borderLight),
    focusedBorder: border(AppColors.secondary),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  );
}
