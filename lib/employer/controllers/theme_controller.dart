import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../storage/app_preferences.dart';

/// App is locked to light mode (device dark mode is ignored).
class EmployerThemeController extends GetxController {
  static EmployerThemeController get to => Get.find();

  final _themeMode = ThemeMode.light.obs;

  ThemeMode get themeMode => ThemeMode.light;

  bool get isLight => true;

  bool get isDark => false;

  @override
  void onInit() {
    super.onInit();
    _forceLight();
  }

  void _forceLight() {
    _themeMode.value = ThemeMode.light;
    AppPreferences.saveThemeMode(ThemeMode.light);
    Get.changeThemeMode(ThemeMode.light);
  }

  void setTheme(ThemeMode mode) {
    // Dark / system not allowed — always stay light.
    _forceLight();
  }

  void toggleTheme() {
    // No-op: app always uses light mode.
    _forceLight();
  }
}
