import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:ohoenokri/app/services/app_translations.dart';
import 'package:ohoenokri/app/services/localization_service.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/employer/controllers/language_controller.dart';
import 'package:ohoenokri/employer/models/notification_model.dart';
import 'package:ohoenokri/employer/models/subscription_model.dart';
import 'package:ohoenokri/employer/modules/about/about_screen.dart';
import 'package:ohoenokri/employer/modules/dashboard/dashboard_controller.dart';
import 'package:ohoenokri/employer/modules/help_support/help_support_controller.dart';
import 'package:ohoenokri/employer/modules/help_support/help_support_screen.dart';
import 'package:ohoenokri/employer/modules/language/language_screen.dart';
import 'package:ohoenokri/employer/modules/notifications/notifications_controller.dart';
import 'package:ohoenokri/employer/modules/notifications/notifications_screen.dart';
import 'package:ohoenokri/employer/modules/settings/settings_controller.dart';
import 'package:ohoenokri/employer/modules/settings/settings_screen.dart';
import 'package:ohoenokri/employer/modules/settings/static_page_screen.dart';
import 'package:ohoenokri/employer/modules/subscription/subscription_controller.dart';
import 'package:ohoenokri/employer/modules/subscription/subscription_screen.dart';
import 'package:ohoenokri/employer/modules/subscription/subscription_success_dialog.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final storage = await Directory.systemTemp.createTemp('employer_pages_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storage.path,
        );
    await GetStorage('GetStorage', storage.path).initStorage;
    await LocalizationService().init();
    await (FontLoader('Poppins')
          ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf')))
        .load();
  });
  tearDown(Get.reset);

  testWidgets(
    'tablet centers subscription controls and keeps plan details readable',
    (tester) async {
      Get.put<SubscriptionController>(_SubscriptionFixture());
      await _pump(
        tester,
        const SubscriptionScreen(),
        size: const Size(1024, 768),
      );
      final viewport = find.byType(CustomScrollView);
      expect(tester.getSize(viewport).width, 680);
      expect(tester.getCenter(viewport).dx, 512);
      final details = find.widgetWithText(TextButton, TKeys.viewPlanDetails.tr);
      await tester.ensureVisible(details);
      await tester.pumpAndSettle();
      await tester.tap(details.hitTestable());
      await tester.pumpAndSettle();
      final detailsList = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ListView),
      );
      expect(tester.getSize(detailsList).width, 640);
      expect(tester.getCenter(detailsList).dx, 512);
      expect(
        find.textContaining(TKeys.buyNow.tr).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'plan details and purchase control fit at 320 dp and 200% Hindi text',
    (tester) async {
      final controller = _SubscriptionFixture();
      Get.put<SubscriptionController>(controller);
      await _pump(tester, const SubscriptionScreen());

      final details = find.widgetWithText(TextButton, TKeys.viewPlanDetails.tr);
      await tester.scrollUntilVisible(details, 200);
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(tester.element(details), alignment: 0.5);
      await tester.tap(details.hitTestable());
      await tester.pumpAndSettle();

      expect(find.text(TKeys.planDetails.tr), findsOneWidget);
      final buy = find.textContaining(TKeys.buyNow.tr).hitTestable();
      expect(buy, findsOneWidget);
      await tester.tap(buy);
      await tester.pumpAndSettle();
      expect(controller.selectedPlan, _paidPlan);
      expect(find.text(TKeys.planDetails.tr), findsNothing);

      controller.currentSub.value = const CurrentSubscriptionData(
        hasActivePlan: true,
        jobsVisibleToUsers: true,
        canRepurchaseSamePlan: false,
        expiresAt: '2027-01-22',
        message: 'आपके प्लान में भर्ती के लिए अतिरिक्त सुविधाएँ उपलब्ध हैं।',
        plan: _paidPlan,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(TKeys.buyNow.tr), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('purchase confirmation fits and Done calls back at 200% text', (
    tester,
  ) async {
    var acknowledged = false;
    await _pump(
      tester,
      Scaffold(
        body: TextButton(
          onPressed: () => Get.dialog(
            SubscriptionSuccessDialog(onDone: () => acknowledged = true),
          ),
          child: const Text('Show confirmation'),
        ),
      ),
      size: const Size(320, 420),
    );
    await tester.tap(find.text('Show confirmation'));
    await tester.pumpAndSettle();
    expect(find.text(TKeys.planPurchasedTitle.tr), findsOneWidget);
    final done = find.text(TKeys.done.tr);
    expect(done.hitTestable(), findsOneWidget);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(acknowledged, isTrue);
    expect(find.byType(SubscriptionSuccessDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'notification text, read action and clear confirmation fit in Hindi',
    (tester) async {
      final controller = _NotificationsFixture();
      Get.put<NotificationsController>(controller);
      await _pump(tester, const NotificationsScreen());
      expect(controller.opens, 1);

      final title = find.text(controller.items.single.title);
      await tester.scrollUntilVisible(title, 80);
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(controller.lastRead, '42');
      expect(controller.items.single.isRead, isTrue);

      await tester.tap(find.byTooltip('notifications_clear_action'.tr));
      await tester.pumpAndSettle();
      expect(find.text('notifications_clear_title'.tr), findsOneWidget);
      await tester.tap(find.text(TKeys.cancel.tr).hitTestable());
      await tester.pumpAndSettle();
      expect(controller.clears, 0);

      await tester.tap(find.byTooltip('notifications_clear_action'.tr));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('notifications_clear_action'.tr).hitTestable(),
      );
      await tester.pumpAndSettle();
      expect(controller.clears, 1);
      expect(find.text(TKeys.noNotificationsYet.tr), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('settings and the legal reader retain their existing controls', (
    tester,
  ) async {
    final language = _LanguageFixture();
    final settings = _SettingsFixture();
    Get.put<LanguageController>(language);
    Get.put<SettingsController>(settings);
    await _pump(
      tester,
      const SettingsScreen(),
      pages: [
        GetPage(name: '/policy-layout', page: () => const StaticPageScreen()),
      ],
    );
    await tester.tap(find.byType(RadioListTile<String>).first);
    await tester.pumpAndSettle();
    expect(language.locale.languageCode, 'en');

    final toggle = find.byType(SwitchListTile);
    await tester.scrollUntilVisible(toggle, 100);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(settings.notificationsEnabled, isFalse);

    final terms = find.text(TKeys.termsConditions.tr);
    await tester.scrollUntilVisible(terms, 180);
    await tester.tap(terms.hitTestable());
    await tester.pumpAndSettle();
    expect(settings.opened, 'terms_and_conditions');
    expect(find.text('व्यावसायिक उपयोग की विस्तृत शर्तें'), findsOneWidget);
    expect(find.text('आवेदक की जानकारी की सुरक्षा'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'support keeps full contact details and reachable ticket fields',
    (tester) async {
      Get.put(HelpSupportController());
      await _pump(
        tester,
        const HelpSupportScreen(),
        locale: const Locale('en', 'US'),
      );
      final email = find.text('support@ohoenokri.com');
      expect(email, findsOneWidget);
      expect(tester.widget<Text>(email).overflow, isNull);
      final scrollable = find.byType(Scrollable).first;
      final question = find.text(TKeys.faqPostJobQ.tr);
      await tester.scrollUntilVisible(question, 140, scrollable: scrollable);
      await tester.tap(question.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text(TKeys.faqPostJobA.tr), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(TKeys.submitTicket.tr),
        240,
        scrollable: scrollable,
      );
      expect(find.text(TKeys.submitTicket.tr).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('About fallback content stays readable at 200% Hindi text', (
    tester,
  ) async {
    Get.put<DashboardController>(_AboutFixture());
    await _pump(tester, const AboutScreen());
    expect(find.text(TKeys.aboutHeaderTitle.tr).hitTestable(), findsOneWidget);
    final lastSection = find.text(TKeys.ourCommitmentTitle.tr);
    await tester.scrollUntilVisible(lastSection, 300);
    expect(lastSection.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'language options and Continue are reachable in a short viewport',
    (tester) async {
      Get.put<LanguageController>(_LanguageFixture());
      await _pump(tester, const LanguageScreen(), size: const Size(320, 420));
      final next = find.text(TKeys.continueText.tr);
      await tester.scrollUntilVisible(next, 160);
      expect(next.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  Locale locale = const Locale('hi', 'IN'),
  Size size = const Size(320, 568),
  List<GetPage<dynamic>> pages = const [],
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
        translations: AppTranslations(),
        theme: AppThemes.lightTheme,
        home: home,
        getPages: pages,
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

const _paidPlan = SubscriptionPlan(
  id: 20,
  name: 'विस्तृत भर्ती और उम्मीदवार प्रबंधन सदस्यता योजना',
  price: 12500,
  formattedPrice: '₹12,500',
  validityDays: 90,
  durationLabel: 'नब्बे दिनों के लिए मान्य',
  features: SubscriptionFeatures(
    durationLabel: '',
    jobPosts: 50,
    featuredJobs: 25,
    resumeViews: 120,
  ),
  isFree: false,
  status: 'active',
  canPurchase: true,
  benefits: ['विस्तृत उम्मीदवार प्रोफ़ाइल और आवेदन देखने की सुविधा'],
);

class _SubscriptionFixture extends SubscriptionController {
  SubscriptionPlan? selectedPlan;

  // The fixture supplies plans without setting up the payment plugin.
  @override
  // ignore: must_call_super
  void onInit() {
    plans.assignAll([_paidPlan]);
    setSuccess();
  }

  @override
  void onClose() {}

  @override
  Future<void> initiatePurchase(SubscriptionPlan plan) async =>
      selectedPlan = plan;
}

class _NotificationsFixture extends NotificationsController {
  final items = [
    NotificationModel(
      id: '42',
      title: 'कार्यालय समन्वयक पद के लिए उम्मीदवार की प्रोफ़ाइल उपलब्ध है',
      message:
          'आवेदक के अनुभव और योग्यता की पूरी जानकारी आवेदन विवरण में देख सकते हैं।',
      type: '',
      timeAgo: 'आज सुबह',
      createdAt: DateTime(2026, 12, 22),
    ),
  ].obs;
  final busy = false.obs;
  int opens = 0;
  int clears = 0;
  String? lastRead;

  // The fixture owns its inbox and does not subscribe to account changes.
  @override
  // ignore: must_call_super
  void onInit() => setSuccess();

  @override
  void onClose() {}

  @override
  List<NotificationModel> get notifications => items;

  @override
  RxBool get clearing => busy;

  @override
  String? get clearSession => 'fixture';

  @override
  Future<void> openAndMarkAllRead() async {
    opens++;
  }

  @override
  Future<void> markRead(String id) async {
    lastRead = id;
    items[0] = items[0].copyWith(isRead: true);
  }

  @override
  Future<bool> clearAll() async {
    clears++;
    items.clear();
    setEmpty();
    return true;
  }
}

class _LanguageFixture extends LanguageController {
  final selected = const Locale('hi', 'IN').obs;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Locale get locale => selected.value;

  @override
  Future<void> changeLanguage(String langCode, String countryCode) async {
    selected.value = Locale(langCode, countryCode);
  }
}

class _AboutFixture extends DashboardController {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> loadEmployerAbout() async {}
}

class _SettingsFixture extends SettingsController {
  final loading = false.obs;
  String? opened;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  bool get pagesLoading => loading.value;

  @override
  bool hasPage(String key) => key == 'terms_and_conditions';

  @override
  void openPage(String key) {
    opened = key;
    Get.toNamed(
      '/policy-layout',
      arguments: {
        'title': 'व्यावसायिक उपयोग की विस्तृत शर्तें',
        'content':
            '<h2>आवेदक की जानकारी की सुरक्षा</h2><p>प्रोफ़ाइल जानकारी सुरक्षित रखें।</p>',
      },
    );
  }
}
