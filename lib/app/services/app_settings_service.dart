import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;

import '../data/api_config.dart';

/// Fetches /business-settings once at app startup and exposes reactive
/// values for theme colors and app name.
class AppSettingsService extends GetxService {
  static AppSettingsService get to => Get.find();

  // ── Theme ──────────────────────────────────────────────────────────────────
  final Rx<Color> primaryColor = const Color(0xFF095BAC).obs;
  final Rx<Color> secondaryColor = const Color(0xFFFD6418).obs;
  final Rx<Color> textInverseColor = const Color(0xFFFFFFFF).obs;

  // ── Branding ───────────────────────────────────────────────────────────────
  final RxString appName = 'OhoEnokri'.obs;
  final RxString tagline = ''.obs;

  // ── State ──────────────────────────────────────────────────────────────────
  final RxBool isLoaded = false.obs;

  static const _cacheKey = 'business_settings_cache';

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  /// Last successful theme/branding. Lets the first frame open without waiting
  /// on the network.
  void restoreCached() {
    final raw = GetStorage().read(_cacheKey);
    if (raw is Map) {
      _applyBusiness(Map<String, dynamic>.from(raw));
    }
  }

  Future<AppSettingsService> init() async {
    await _fetchSettings();
    return this;
  }

  // ── Private ────────────────────────────────────────────────────────────────

  Future<void> _fetchSettings() async {
    try {
      final url = Uri.parse(
          '${ApiConfig().baseUrl}${ApiConfig.businessSettingsEndpoint}');

      final response = await http
          .get(url, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final business =
            (json['data'] as Map<String, dynamic>)['business'] as Map<String, dynamic>;
        _applyBusiness(business);
        GetStorage().write(_cacheKey, business);
      }
    } catch (_) {
      // On any error (network, parse, timeout) keep default values.
    } finally {
      isLoaded.value = true;
    }
  }

  void _applyBusiness(Map<String, dynamic> business) {
    appName.value = (business['name'] as String?) ?? appName.value;
    tagline.value = (business['tagline'] as String?) ?? tagline.value;

    final theme = business['theme'];
    if (theme is! Map) return;
    primaryColor.value =
        _hexToColor(theme['primary'] as String?) ?? primaryColor.value;
    secondaryColor.value =
        _hexToColor(theme['secondary'] as String?) ?? secondaryColor.value;
    textInverseColor.value =
        _hexToColor(theme['text_inverse'] as String?) ?? textInverseColor.value;
  }

  Color? _hexToColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    final h = hex.replaceAll('#', '');
    if (h.length == 6) {
      return Color(int.parse('FF$h', radix: 16));
    }
    return null;
  }
}
