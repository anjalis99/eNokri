import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/localization_controller.dart';
import '../modules/dashboard/dashboard_controller.dart';

class LanguageController extends GetxController {
  static LanguageController get to => Get.find();

  final _locale = const Locale('hi', 'IN').obs;

  Locale get locale => _locale.value;

  LocalizationController get _localizationController =>
      Get.find<LocalizationController>();

  @override
  void onInit() {
    super.onInit();
    _syncLocaleFromLocalization();
    ever(_localizationController.currentLanguage, _applyLanguageCode);
  }

  void _syncLocaleFromLocalization() {
    final lang = _localizationController.currentLanguage.value;
    _locale.value = _localeForLanguageCode(lang);
  }

  void _applyLanguageCode(String langCode) {
    _locale.value = _localeForLanguageCode(langCode);
    _refreshLocalizedEmployerContent();
  }

  Locale _localeForLanguageCode(String langCode) {
    return Locale(langCode, langCode == 'hi' ? 'IN' : 'US');
  }

  Future<void> changeLanguage(String langCode, String countryCode) async {
    await _localizationController.setLanguage(langCode);
    _locale.value = Locale(langCode, countryCode);
    _refreshLocalizedEmployerContent();
  }

  /// Reload About/features so Home + Read More match the selected language.
  void _refreshLocalizedEmployerContent() {
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadEmployerAbout();
    }
  }

  bool get isEnglish => _locale.value.languageCode == 'en';
  bool get isHindi => _locale.value.languageCode == 'hi';
}
