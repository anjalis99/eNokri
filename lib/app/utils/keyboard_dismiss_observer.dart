import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/category_jobs_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/search_jobs_controller.dart';
import '../utils/app_utils.dart';

/// Ensures soft keyboard is closed on every navigator push/pop/replace.
/// Also blocks Search focus restoration after Back (common Android issue).
class KeyboardDismissObserver extends NavigatorObserver {
  void _dismiss() {
    // Always hide keyboard on route change once.
    AppUtils.hideKeyboard();

    // On Search tab, do NOT disable the field or schedule more hideKeyboard
    // calls — those were stealing focus while the user was typing.
    if (_isOnSearchTab()) return;

    _clearStaleSearchFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isOnSearchTab()) return;
      AppUtils.hideKeyboard();
      _clearStaleSearchFocus();
    });
  }

  bool _isOnSearchTab() {
    try {
      if (Get.isRegistered<HomeController>()) {
        return Get.find<HomeController>().tabIndex.value == 1;
      }
    } catch (_) {}
    return false;
  }

  void _clearStaleSearchFocus() {
    try {
      if (Get.isRegistered<HomeController>()) {
        final tab = Get.find<HomeController>().tabIndex.value;
        if (tab == 1) return;
        if (Get.isRegistered<SearchJobsController>()) {
          Get.find<SearchJobsController>().setSearchTabActive(false);
        }
      } else if (Get.isRegistered<SearchJobsController>()) {
        Get.find<SearchJobsController>().setSearchTabActive(false);
      }
      if (Get.isRegistered<CategoryJobsController>()) {
        Get.find<CategoryJobsController>().blurSearchField();
      }
    } catch (_) {}
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _dismiss();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _dismiss();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _dismiss();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _dismiss();
}
