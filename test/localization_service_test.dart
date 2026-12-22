import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/services/localization_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalizationService', () {
    test('unknown key returns safe fallback without throwing', () async {
      final service = LocalizationService();
      await service.init(language: 'en');

      expect(
        () => service.translate('__missing_key_xyz__'),
        returnsNormally,
      );
      expect(service.translate('__missing_key_xyz__'), '__missing_key_xyz__');
    });

    test('Hindi lookup resolves known JSON keys', () async {
      final service = LocalizationService();
      await service.init(language: 'hi');

      expect(service.translate('login_link'), 'लॉगिन करें');
      expect(service.translate('select_language'), 'भाषा चुनें!');
    });

    test('nested key resolves via dotted path', () async {
      final service = LocalizationService();
      await service.init(language: 'en');

      expect(service.translate('common.success'), 'Success');
    });

    test('translate never returns empty string for known keys', () async {
      final service = LocalizationService();
      await service.init(language: 'hi');

      final hindiResult = service.translate('select_language');
      expect(hindiResult, isNotEmpty);
      expect(hindiResult, isNot('select_language'));
    });
  });
}
