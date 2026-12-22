import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../services/app_translations.dart';
import '../services/localization_service.dart';
import '../../employer/storage/app_preferences.dart';

class LocalizationController extends GetxController {
  final _storage = GetStorage();
  final _localizationService = LocalizationService();

  final RxString currentLanguage = LocalizationService.defaultLanguage.obs;
  final RxList<String> supportedLanguages = <String>[].obs;

  static const String _languageKey = 'selectedLanguage';

  @override
  void onInit() {
    super.onInit();
    _initLocalization();
  }

  void _initLocalization() {
    // Load supported languages
    supportedLanguages.value = LocalizationService.supportedLanguages;

    // Read saved language preference (main() already loaded the JSON data)
    final savedLanguage = _storage.read(_languageKey);
    final languageToLoad = savedLanguage ?? LocalizationService.defaultLanguage;

    // Set current language — initial locale is handled by GetMaterialApp's
    // locale parameter, so no Get.updateLocale() call needed here.
    currentLanguage.value = languageToLoad;
  }

  /// Change language and save preference
  Future<void> setLanguage(String language) async {
    if (!LocalizationService.isLanguageSupported(language)) {
      return;
    }

    await _localizationService.setLanguage(language);

    // Update current language
    currentLanguage.value = language;

    // Save preference
    await _storage.write(_languageKey, language);

    // Update GetX locale — triggers immediate rebuild of all .tr strings
    Get.addTranslations(AppTranslations().keys);
    Get.updateLocale(Locale(language));
    AppPreferences.saveLocale(language, language == 'hi' ? 'IN' : 'US');
  }

  /// Get translation for key
  String translate(String key) {
    return _localizationService.translate(key);
  }

  /// Get language name in its own language
  String getLanguageName(String language) {
    return LocalizationService.getLanguageName(language);
  }

  /// Check if current language is English
  bool get isEnglish => currentLanguage.value == 'en';

  /// Check if current language is Hindi
  bool get isHindi => currentLanguage.value == 'hi';

  /// Get current locale
  Locale get locale => Locale(currentLanguage.value);
}
