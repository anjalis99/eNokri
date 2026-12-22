import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../themes/app_themes.dart';

class ThemeController extends GetxController {
  final GetStorage _storage = GetStorage();
  static const String _themeKey = 'isDarkTheme';

  /// App is locked to Light mode only.
  final RxBool isDarkTheme = false.obs;

  @override
  void onInit() {
    super.onInit();
    _forceLightTheme();
  }

  void _forceLightTheme() {
    isDarkTheme.value = false;
    _storage.write(_themeKey, false);
    Get.changeTheme(AppThemes.lightTheme);
    Get.changeThemeMode(ThemeMode.light);
  }

  /// Dark mode disabled — always stays Light.
  void toggleTheme() {
    _forceLightTheme();
  }

  ThemeData get currentTheme => AppThemes.lightTheme;
}
