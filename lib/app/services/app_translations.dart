import 'package:get/get.dart';
import 'localization_service.dart';
import '../../employer/localization/en_US.dart';
import '../../employer/localization/hi_IN.dart';

class AppTranslations extends Translations {
  final Map<String, String> _en;
  final Map<String, String> _hi;

  AppTranslations()
      : _en = _merge(LocalizationService.enTranslations, enUS),
        _hi = _merge(LocalizationService.hiTranslations, hiIN);

  /// Employer-specific keys are added; User copy wins on shared keys.
  static Map<String, String> _merge(
    Map<String, String> user,
    Map<String, String> employer,
  ) {
    return {...employer, ...user};
  }

  @override
  Map<String, Map<String, String>> get keys => {
        'en': _en,
        'hi': _hi,
        'en_US': _en,
        'hi_IN': _hi,
      };
}
