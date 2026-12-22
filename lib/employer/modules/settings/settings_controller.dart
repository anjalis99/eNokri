import 'package:get/get.dart';
import '../../core/base_controller.dart';
import '../../controllers/language_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../repositories/app_settings_repository.dart';
import '../../routes/app_routes.dart';

class SettingsController extends BaseController {
  static SettingsController get to => Get.find();

  EmployerThemeController get themeCtrl => Get.find<EmployerThemeController>();
  LanguageController get langCtrl => Get.find<LanguageController>();

  final _notificationsEnabled = true.obs;
  bool get notificationsEnabled => _notificationsEnabled.value;

  void toggleNotifications(bool val) => _notificationsEnabled.value = val;

  // ── Legal pages ───────────────────────────────────────────────────────────
  final _legalPages = <String, Map<String, dynamic>>{}.obs;
  final _pagesLoading = false.obs;

  bool get pagesLoading => _pagesLoading.value;
  bool hasPage(String key) => _legalPages.containsKey(key);

  @override
  void onInit() {
    super.onInit();
    _fetchSettings();
  }

  Future<void> _fetchSettings() async {
    _pagesLoading.value = true;
    try {
      final data = await AppSettingsRepository.instance.getSettings();
      final legal = data['legal'] as Map?;
      if (legal != null) {
        _legalPages.value = legal.map(
          (k, v) => MapEntry(k as String, Map<String, dynamic>.from(v as Map)),
        );
      }
    } catch (_) {
      // silently ignore — pages simply stay empty
    } finally {
      _pagesLoading.value = false;
    }
  }

  void openPage(String key) async {
    // If still loading, wait for it to finish first
    if (_pagesLoading.value) {
      await Future.doWhile(() async {
        await Future.delayed(const Duration(milliseconds: 100));
        return _pagesLoading.value;
      });
    }
    // If data still missing, try fetching once more
    if (_legalPages.isEmpty) {
      await _fetchSettings();
    }
    final page = _legalPages[key];
    if (page == null) return;
    Get.toNamed(
      AppRoutes.staticPage,
      arguments: {
        'title': page['title'] as String? ?? '',
        'content': page['content'] as String? ?? '',
      },
    );
  }
}
