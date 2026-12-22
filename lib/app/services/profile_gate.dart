import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/api_service.dart';
import '../data/user_storage.dart';
import '../themes/app_colors.dart';
import '../utils/app_utils.dart';
import 'profile_completion_flow.dart';
import 'profile_completion_service.dart';

/// Shared gate for educated users before Job Apply / Job Request.
class ProfileGate {
  static bool _busy = false;

  /// Returns `true` if the user can proceed (uneducated, or profile complete).
  /// If incomplete, shows percent + missing sections and navigates to the
  /// first incomplete section when the user taps update.
  static Future<bool> ensureCanProceed({
    String? titleKey,
    String? descriptionKey,
  }) async {
    final userType = UserStorage().userType.toLowerCase();
    if (userType != 'educated') return true;

    // Prevent double-tap stacking multiple "checking profile" dialogs.
    if (_busy) return false;
    _busy = true;

    ProfileCompletionResult? result;
    try {
      AppUtils.showLoadingDialog(
        message: AppUtils.tr('checking_profile'),
      );

      result = await ProfileCompletionService.check(ApiService()).timeout(
        const Duration(seconds: 20),
      );
    } catch (_) {
      AppUtils.showError(AppUtils.tr('something_went_wrong'));
      return false;
    } finally {
      // Always kill the loader — even if Get.isDialogOpen is stale.
      AppUtils.closeDialog();
      _busy = false;
    }

    if (result == null) return false;
    if (result.isComplete) return true;

    await _showIncompleteDialog(
      result: result,
      titleKey: titleKey ?? 'complete_profile_required_title',
      descriptionKey: descriptionKey ?? 'complete_profile_required_desc',
    );
    return false;
  }

  static String _formatPendingDetails(ProfileCompletionResult result) {
    final buffer = StringBuffer();
    for (final sectionKey in result.missingSectionKeys) {
      buffer.writeln('• ${AppUtils.tr(sectionKey)}');
      for (final fieldKey in result.missingFieldsFor(sectionKey)) {
        buffer.writeln('   ◦ ${AppUtils.tr(fieldKey)}');
      }
    }
    return buffer.toString().trim();
  }

  static Future<void> _showIncompleteDialog({
    required ProfileCompletionResult result,
    required String titleKey,
    required String descriptionKey,
  }) async {
    // Ensure checking-profile loader is gone before the alert.
    AppUtils.closeDialog();

    final pendingDetails = _formatPendingDetails(result);
    final percent = result.percentComplete;

    await Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          AppUtils.tr(titleKey),
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppUtils.tr('profile_completion_percent')
                    .replaceAll('{percent}', '$percent'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                AppUtils.tr(descriptionKey),
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.textLabel,
                ),
              ),
              if (pendingDetails.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  AppUtils.tr('profile_missing_details'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  pendingDetails,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.textLabel,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(AppUtils.tr('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              ProfileCompletionFlow.start(
                result.missingSectionKeys,
                missingFieldsBySection: result.missingFieldsBySection,
                reopenApplyOnDone: true,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(AppUtils.tr('update_now')),
          ),
        ],
      ),
      barrierDismissible: true,
    );
  }
}
