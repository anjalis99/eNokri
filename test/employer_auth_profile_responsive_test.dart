import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:ohoenokri/app/controllers/localization_controller.dart';
import 'package:ohoenokri/app/routes/app_pages.dart';
import 'package:ohoenokri/app/services/app_settings_service.dart';
import 'package:ohoenokri/app/services/app_translations.dart';
import 'package:ohoenokri/app/services/localization_service.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/app/views/auth/welcome_view.dart';
import 'package:ohoenokri/app/views/language/language_view.dart';
import 'package:ohoenokri/employer/constants/app_constants.dart';
import 'package:ohoenokri/employer/localization/en_US.dart';
import 'package:ohoenokri/employer/localization/hi_IN.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/modules/auth/auth_controller.dart';
import 'package:ohoenokri/employer/modules/auth/screens/employer_intro_screen.dart';
import 'package:ohoenokri/employer/modules/auth/screens/login_screen.dart';
import 'package:ohoenokri/employer/modules/auth/screens/otp_screen.dart';
import 'package:ohoenokri/employer/modules/auth/screens/signup_screen.dart';
import 'package:ohoenokri/employer/modules/company_registration/company_reg_controller.dart';
import 'package:ohoenokri/employer/modules/company_registration/company_reg_screen.dart';
import 'package:ohoenokri/employer/modules/profile/profile_controller.dart';
import 'package:ohoenokri/employer/modules/profile/profile_screen.dart';
import 'package:ohoenokri/employer/modules/profile_setup/profile_setup_controller.dart';
import 'package:ohoenokri/employer/modules/profile_setup/profile_setup_screen.dart';
import 'package:ohoenokri/employer/routes/app_routes.dart';
import 'package:ohoenokri/employer/widgets/city_locality_picker.dart';
import 'package:ohoenokri/employer/widgets/common_button.dart';
import 'package:ohoenokri/shared/auth/account_selection_view.dart';
import 'package:pinput/pinput.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');

  setUpAll(() async {
    final storage = await Directory.systemTemp.createTemp('employer_auth_ui_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (_) async => storage.path);
    await GetStorage('GetStorage', storage.path).initStorage;
    await LocalizationService().init();
    final font = FontLoader('Poppins')
      ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  tearDown(Get.reset);

  for (final locale in [const Locale('en', 'US'), const Locale('hi', 'IN')]) {
    testWidgets(
      'language, welcome and account selection reach Employer at 200% text in $locale',
      (tester) async {
        Get.put(AppSettingsService());
        Get.put(LocalizationController()).currentLanguage.value =
            locale.languageCode;
        await _pump(
          tester,
          const LanguageView(),
          locale: locale,
          withSharedTranslations: true,
          routes: [
            GetPage(name: Routes.welcome, page: () => const WelcomeView()),
            GetPage(
              name: Routes.accountSelection,
              page: () => const AccountSelectionView(),
            ),
            GetPage(
              name: AppRoutes.employerIntro,
              page: () => const EmployerIntroScreen(),
            ),
          ],
        );
        final continueButton = find.text('continue'.tr);
        await tester.scrollUntilVisible(continueButton, 220);
        await Scrollable.ensureVisible(
          tester.element(continueButton),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        await tester.tap(continueButton.hitTestable());
        await tester.pumpAndSettle();
        final start = find.text('welcome_get_started'.tr);
        await tester.scrollUntilVisible(start, 220);
        await Scrollable.ensureVisible(tester.element(start), alignment: 0.5);
        await tester.pumpAndSettle();
        await tester.tap(start.hitTestable());
        await tester.pumpAndSettle();
        final employer = find.text('role_employer_title'.tr);
        await tester.scrollUntilVisible(employer, 220);
        await Scrollable.ensureVisible(
          tester.element(employer),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(
          tester.renderObject<RenderBox>(employer).constraints.maxWidth,
          greaterThan(200),
        );
        await tester.tap(employer.hitTestable());
        await tester.pumpAndSettle();
        expect(find.byType(EmployerIntroScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'city and tehsil pickers keep results reachable above a landscape keyboard',
    (tester) async {
      final controller = _LocationFixture();
      await _pump(
        tester,
        Scaffold(
          body: SafeArea(child: CityLocalityPickerFields(picker: controller)),
        ),
        size: const Size(640, 360),
      );
      await tester.tap(find.text(hiIN[TKeys.selectCity]!));
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      await tester.tap(input);
      tester.view.viewInsets = const FakeViewPadding(bottom: 214);
      tester.view.padding = const FakeViewPadding(top: 24);
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Bhopal');
      await tester.pumpAndSettle();
      final city = find.widgetWithText(ListTile, 'Bhopal');
      await tester.scrollUntilVisible(
        city,
        75,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(city), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(city.hitTestable());
      await tester.pumpAndSettle();
      expect(controller.cityId, 2);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text(hiIN[TKeys.selectTehsil]!));
      await tester.pumpAndSettle();
      await tester.tap(input);
      tester.view.viewInsets = const FakeViewPadding(bottom: 214);
      await tester.pumpAndSettle();
      final locality = find.widgetWithText(ListTile, 'Huzur');
      await tester.scrollUntilVisible(
        locality,
        75,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(locality), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(locality.hitTestable());
      await tester.pumpAndSettle();
      expect(controller.localityId, 5);
      expect(tester.takeException(), isNull);
    },
  );

  for (final (screen, description) in [
    (const LoginScreen(), 'login'),
    (const SignupScreen(), 'signup'),
  ]) {
    testWidgets(
      '$description actions remain reachable at 320 dp and 200% text',
      (tester) async {
        await _pump(tester, screen);
        final mobile = find.byType(TextFormField);
        final requestOtp = find.widgetWithText(AppButton, hiIN[TKeys.getOtp]!);
        await tester.ensureVisible(requestOtp);
        await tester.pumpAndSettle();
        expect(requestOtp.hitTestable(), findsOneWidget);

        await tester.tap(requestOtp);
        await tester.pumpAndSettle();
        expect(tester.state<FormFieldState<String>>(mobile).hasError, isTrue);

        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        await tester.ensureVisible(mobile);
        await tester.enterText(mobile, '9876543210');
        await tester.pumpAndSettle();
        final terms = find.byType(Checkbox);
        await Scrollable.ensureVisible(tester.element(terms), alignment: 0.4);
        await tester.pumpAndSettle();
        await tester.tap(terms);
        await tester.pumpAndSettle();
        expect(tester.widget<Checkbox>(terms).value, isTrue);
        await Scrollable.ensureVisible(
          tester.element(requestOtp),
          alignment: 0.5,
        );
        await tester.pumpAndSettle();
        expect(requestOtp.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'OTP keeps focus as the keyboard opens and actions remain reachable',
    (tester) async {
      const mobile = '9876543210';
      final controller =
          Get.put<EmployerAuthController>(_OtpController(), tag: 'layout')
              as _OtpController;
      await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Get.toNamed(
                AppRoutes.otpVerification,
                arguments: {
                  'authTag': 'layout',
                  'mobile': mobile,
                  'isLogin': true,
                },
              ),
              child: const Text('Open OTP'),
            ),
          ),
        ),
        routes: [
          GetPage(
            name: AppRoutes.otpVerification,
            page: () => const OtpScreen(),
          ),
        ],
      );
      await tester.tap(find.text('Open OTP'));
      await tester.pumpAndSettle();
      expect(find.textContaining('अंकों का कोड'), findsOneWidget);
      expect(find.textContaining('@mobile'), findsNothing);

      final input = find.byType(Pinput);
      final editable = find.descendant(
        of: input,
        matching: find.byType(EditableText),
      );
      await tester.ensureVisible(input);
      await tester.tap(input);
      await tester.pump();
      final focusNode = tester.widget<EditableText>(editable).focusNode;
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);

      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pump();
      expect(tester.widget<EditableText>(editable).focusNode, same(focusNode));
      expect(focusNode.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);

      tester.testTextInput.enterText('1234');
      await tester.pumpAndSettle();

      final verify = find.widgetWithText(AppButton, hiIN[TKeys.logIn]!);
      await tester.ensureVisible(verify);
      await tester.pumpAndSettle();
      await tester.tap(verify);
      expect(controller.verifiedCode, '1234');

      final resend = find.widgetWithText(TextButton, hiIN[TKeys.resend]!);
      await tester.ensureVisible(resend);
      await tester.pumpAndSettle();
      await tester.tap(resend);
      expect(controller.resends, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'profile stats and menu can grow with text without a dashboard instance',
    (tester) async {
      final profile = Get.put<ProfileController>(_PreviewProfile());
      profile.headerName.value =
          'A long employer account name with multiple words';
      profile.headerMobile.value = '+91 98765 43210';
      await _pump(tester, const ProfileScreen());

      expect(find.text(profile.headerName.value), findsOneWidget);
      expect(find.text(hiIN[TKeys.totalActiveJobs]!), findsOneWidget);
      final hr = find.text(hiIN[TKeys.hrInformation]!);
      await tester.ensureVisible(hr);
      await tester.pumpAndSettle();
      expect(hr.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('onboarding keeps document and company actions reachable', (
    tester,
  ) async {
    final profile = Get.put<ProfileSetupController>(_PreviewProfileSetup());
    await _pump(tester, const ProfileSetupScreen());
    final aadhaar = find.text(hiIN[TKeys.aadhaarCard]!);
    await tester.ensureVisible(aadhaar);
    await tester.pumpAndSettle();
    await tester.tap(aadhaar);
    await tester.pumpAndSettle();
    expect(profile.idDocumentType, 'aadhaar');
    expect(find.text(hiIN[TKeys.aadhaarFront]!), findsOneWidget);
    expect(find.text(hiIN[TKeys.aadhaarBack]!), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    Get.put(CompanyRegController());
    await _pump(tester, const CompanyRegScreen());
    final submit = find.widgetWithText(AppButton, hiIN[TKeys.submit]!);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  List<GetPage<dynamic>> routes = const [],
  Size size = const Size(320, 568),
  Locale locale = const Locale('hi', 'IN'),
  bool withSharedTranslations = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => GetMaterialApp(
        locale: locale,
        translationsKeys: withSharedTranslations
            ? AppTranslations().keys
            : const {'en_US': enUS, 'hi_IN': hiIN},
        theme: AppThemes.lightTheme,
        getPages: routes,
        home: home,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _LocationFixture extends CityLocalityPickerController {
  @override
  Future<bool> ensureCitiesLoaded({void Function(String)? onError}) async {
    cities.assignAll(const [
      {'id': 1, 'name': 'Indore'},
      {'id': 2, 'name': 'Bhopal'},
    ]);
    return true;
  }

  @override
  Future<void> onCitySelected(Map<String, dynamic> city) async {
    selectedCity.value = city;
    localities.assignAll(const [
      {'id': 5, 'label': 'Huzur'},
    ]);
  }

  @override
  Future<bool> prepareLocalitiesForPicker({
    void Function(String)? onError,
  }) async => true;
}

class _OtpController extends EmployerAuthController {
  _OtpController() : super('layout');

  String? verifiedCode;
  int resends = 0;

  @override
  Future<void> verifyOtp() async {
    assert(otpValue.length == AppConstants.otpLength);
    verifiedCode = otpValue;
  }

  @override
  Future<void> resendOtp() async => resends++;
}

class _PreviewProfile extends ProfileController {
  @override
  Future<void> loadProfile({bool showLoading = true}) async {}
}

class _PreviewProfileSetup extends ProfileSetupController {
  final _picker = _PreviewLocationPicker();

  @override
  CityLocalityPickerController get locationPicker => _picker;
}

class _PreviewLocationPicker extends CityLocalityPickerController {
  @override
  Future<bool> ensureCitiesLoaded({void Function(String)? onError}) async =>
      true;
}
