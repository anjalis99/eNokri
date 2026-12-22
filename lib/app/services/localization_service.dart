import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class LocalizationService {
  static final LocalizationService _instance = LocalizationService._internal();

  factory LocalizationService() {
    return _instance;
  }

  LocalizationService._internal();

  static const List<String> supportedLanguages = ['en', 'hi'];
  static const String defaultLanguage = 'hi';
  static const String fallbackLanguage = 'en';

  late Map<String, dynamic> _translations = {};
  static Map<String, dynamic> _enNestedTranslations = {};

  // Static flat maps used by AppTranslations for GetX .tr support
  static Map<String, String> enTranslations = {};
  static Map<String, String> hiTranslations = {};

  String _currentLanguage = defaultLanguage;

  String get currentLanguage => _currentLanguage;

  Future<void> init({String language = defaultLanguage}) async {
    if (!supportedLanguages.contains(language)) {
      language = defaultLanguage;
    }
    _currentLanguage = language;

    await _loadAllTranslationAssets();
    await _loadTranslations(language);
  }

  Future<void> _loadAllTranslationAssets() async {
    try {
      final enJson =
          await rootBundle.loadString('assets/localization/en.json');
      final decoded = jsonDecode(enJson) as Map<String, dynamic>;
      _enNestedTranslations = decoded;
      enTranslations = _flattenJson(decoded);
    } catch (e) {
      debugPrint('Error loading en translations: $e');
    }

    try {
      final hiJson =
          await rootBundle.loadString('assets/localization/hi.json');
      hiTranslations = _flattenJson(jsonDecode(hiJson) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Error loading hi translations: $e');
    }
  }

  static Map<String, String> _flattenJson(
    Map<String, dynamic> json, [
    String prefix = '',
  ]) {
    final result = <String, String>{};
    json.forEach((key, value) {
      final fullKey = prefix.isEmpty ? key : '$prefix.$key';
      if (value is Map<String, dynamic>) {
        result.addAll(_flattenJson(value, fullKey));
      } else {
        result[fullKey] = value.toString();
      }
    });
    return result;
  }

  Future<void> _loadTranslations(String language) async {
    try {
      final jsonString = await rootBundle.loadString(
        'assets/localization/$language.json',
      );
      _translations = jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Error loading translations for $language: $e');
      if (language != fallbackLanguage) {
        await _loadTranslations(fallbackLanguage);
      } else {
        _translations = Map<String, dynamic>.from(_enNestedTranslations);
      }
    }
  }

  Future<void> setLanguage(String language) async {
    if (!supportedLanguages.contains(language)) {
      return;
    }
    _currentLanguage = language;
    await _loadTranslations(language);
    await _reloadFlatTranslationMaps();
  }

  Future<void> _reloadFlatTranslationMaps() async {
    await _loadAllTranslationAssets();
  }

  String translate(String key) {
    try {
      final current = _resolveTranslation(
        key,
        nestedMap: _translations,
        flatMap: _flatMapForLanguage(_currentLanguage),
      );
      if (_isValidTranslation(current)) {
        return current!;
      }

      if (_currentLanguage != fallbackLanguage) {
        final english = _resolveTranslation(
          key,
          nestedMap: _enNestedTranslations,
          flatMap: enTranslations,
        );
        if (_isValidTranslation(english)) {
          return english!;
        }
      }

      return key;
    } catch (e) {
      return key;
    }
  }

  static String? _resolveTranslation(
    String key, {
    required Map<String, dynamic> nestedMap,
    required Map<String, String> flatMap,
  }) {
    final nested = _lookupNested(nestedMap, key);
    if (_isValidTranslation(nested)) {
      return nested;
    }

    final flat = flatMap[key];
    if (_isValidTranslation(flat)) {
      return flat;
    }

    return null;
  }

  static String? _lookupNested(Map<String, dynamic> map, String key) {
    final keys = key.split('.');
    dynamic value = map;

    for (final part in keys) {
      if (value is Map && value.containsKey(part)) {
        value = value[part];
      } else {
        return null;
      }
    }

    if (value == null) return null;
    return value.toString();
  }

  static Map<String, String> _flatMapForLanguage(String language) {
    return language == fallbackLanguage ? enTranslations : hiTranslations;
  }

  static bool _isValidTranslation(dynamic value) {
    if (value == null) return false;
    if (value is String && value.trim().isEmpty) return false;
    return true;
  }

  Map<String, dynamic> get translations => _translations;

  static bool isLanguageSupported(String language) {
    return supportedLanguages.contains(language);
  }

  static String getLanguageName(String language) {
    switch (language) {
      case 'en':
        return 'English';
      case 'hi':
        return 'हिंदी';
      default:
        return language.toUpperCase();
    }
  }
}
