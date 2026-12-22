import 'package:get_storage/get_storage.dart';

/// Holds runtime-configurable app settings.
/// Base URL can be changed at runtime and survives hot-restart.
class AppConfig {
  AppConfig._();

  static final _box = GetStorage();
  static const _kBaseUrl = 'config_base_url';

  /// Default base URL (change for prod/staging).
  static const String defaultBaseUrl = 'https://ohoenokri.com/api/v1';

  /// Returns the currently configured base URL.
  static String get baseUrl => defaultBaseUrl;

  /// Persists a new base URL. Call [ApiClient.instance.reinit()] after this.
  static void setBaseUrl(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    _box.write(_kBaseUrl, trimmed);
  }

  static void resetBaseUrl() => _box.remove(_kBaseUrl);
}
