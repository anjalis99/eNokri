import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/education_type_change_model.dart';
import '../themes/app_colors.dart';

/// Banner + optional type chips driven by API `education_type_change`.
class EducationTypeChangeSection extends StatelessWidget {
  final EducationTypeChange? change;
  final String currentUserType;
  final bool isSwitching;
  final Future<void> Function(String targetType) onSwitchRequested;

  const EducationTypeChangeSection({
    super.key,
    required this.change,
    required this.currentUserType,
    required this.isSwitching,
    required this.onSwitchRequested,
  });

  @override
  Widget build(BuildContext context) {
    final type = currentUserType.toLowerCase();
    final info = change;
    final visible = info?.visibleTypes ??
        (type.isEmpty ? <String>[] : <String>[type]);

    if (visible.isEmpty && info?.showSwitchOption != true) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'user_type'.tr,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textLabel,
          ),
        ),
        const SizedBox(height: 8),
        if (visible.isNotEmpty)
          Row(
            children: visible.map((t) {
              final selected = type == t;
              final canTap = info?.canSwitchTo(t) == true && !isSwitching;
              return Expanded(
                child: GestureDetector(
                  onTap: canTap ? () => onSwitchRequested(t) : null,
                  child: Container(
                    margin: EdgeInsets.only(
                      right: t == visible.last ? 0 : 8,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.inputBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        t.tr,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textGray,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        if (info?.showSwitchOption == true && info?.prompt != null) ...[
          const SizedBox(height: 12),
          _SwitchPromptCard(
            change: info!,
            isSwitching: isSwitching,
            onAction: () {
              final target = info.primarySwitchTarget;
              if (target != null) onSwitchRequested(target);
            },
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

class _SwitchPromptCard extends StatelessWidget {
  final EducationTypeChange change;
  final bool isSwitching;
  final VoidCallback onAction;

  const _SwitchPromptCard({
    required this.change,
    required this.isSwitching,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final target = change.primarySwitchTarget ?? 'educated';
    final title = EducationTypeChange.localizedSwitchTitle(target);
    final apiMessage = change.prompt?.localizedMessage.trim() ?? '';
    final preferHi = Get.locale?.languageCode == 'hi';
    final apiLooksLocalized = preferHi
        ? RegExp(r'[\u0900-\u097F]').hasMatch(apiMessage)
        : apiMessage.isNotEmpty &&
            !RegExp(r'[\u0900-\u097F]').hasMatch(apiMessage);
    final message = apiLooksLocalized
        ? apiMessage
        : EducationTypeChange.localizedSwitchMessage(target);
    final action = EducationTypeChange.localizedSwitchAction(target);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFE0C2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: AppColors.textLabel,
              ),
            ),
          ],
          if (change.primarySwitchTarget != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: isSwitching ? null : onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.orange,
                  side: const BorderSide(color: AppColors.orange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: isSwitching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        action,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
