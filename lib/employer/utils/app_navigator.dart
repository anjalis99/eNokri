import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../storage/app_preferences.dart';

/// Safe back navigation — never exits the whole app from a back icon.
class AppNavigator {
  AppNavigator._();

  /// Prefer previous route. If none, go Home (logged in) or Login.
  ///
  /// Route pop is prioritized over snackbar/dialog close so one back tap
  /// leaves the current screen (e.g. Profile → Home).
  static void back({dynamic result}) {
    final ctx = Get.context;
    if (ctx != null) {
      final nav = Navigator.maybeOf(ctx);
      if (nav != null && nav.canPop()) {
        nav.pop(result);
        return;
      }
    }

    final root = Get.key.currentState;
    if (root != null && root.canPop()) {
      root.pop(result);
      return;
    }

    // No route to pop — clear overlays, then stay in app.
    if (Get.isSnackbarOpen == true) {
      Get.closeCurrentSnackbar();
      return;
    }
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      Get.back();
      return;
    }

    _goFallback();
  }

  static void _goFallback() {
    if (AppPreferences.isLoggedIn()) {
      if (Get.currentRoute != AppRoutes.main) {
        Get.offAllNamed(AppRoutes.main);
      }
      return;
    }
    if (Get.currentRoute != AppRoutes.login) {
      Get.offAllNamed(AppRoutes.login);
    }
  }

  /// System / Android back on root Main shell.
  static bool handleMainShellBack({
    required int selectedTab,
    required void Function(int) goTab,
    required Future<void> Function() onExitRequest,
  }) {
    if (Get.isSnackbarOpen == true) {
      Get.closeCurrentSnackbar();
      return true;
    }
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) {
      Get.back();
      return true;
    }
    // My Jobs → Home first, don't exit
    if (selectedTab != 0) {
      goTab(0);
      return true;
    }
    onExitRequest();
    return true;
  }
}
