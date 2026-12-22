import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/employer/localization/en_US.dart';
import 'package:ohoenokri/employer/localization/hi_IN.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/models/user_requirement_model.dart';
import 'package:ohoenokri/employer/modules/candidates/application_detail_controller.dart';
import 'package:ohoenokri/employer/modules/candidates/screens/application_detail_screen.dart';
import 'package:ohoenokri/employer/modules/job_requests/job_request_detail_controller.dart';
import 'package:ohoenokri/employer/modules/job_requests/screens/job_request_detail_screen.dart';
import 'package:ohoenokri/employer/widgets/common_button.dart';
import 'package:ohoenokri/employer/widgets/recruitment_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final storage = await Directory.systemTemp.createTemp(
      'recruitment_layout_',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => storage.path,
        );
    await GetStorage('GetStorage', storage.path).initStorage;
    final fonts = FontLoader('Poppins')
      ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await fonts.load();
  });

  tearDown(Get.reset);

  testWidgets(
    'request actions fit at 320 dp and 200% Hindi text and follow status',
    (tester) async {
      final controller = _RequestFixture()
        ..requirement.value = const UserRequirementModel(
          id: '42',
          status: 'pending',
          userName: 'कार्यालय प्रशासन और ग्राहक सहायता के लिए लंबा नाम',
          category: 'कार्यालय प्रशासन और ग्राहक सेवाएँ',
          locationLabel: 'महाराणा प्रताप नगर, भोपाल, मध्य प्रदेश',
          contactPhone: '+91 98765 43210',
        );
      Get.put<EmployerJobRequestDetailController>(controller);
      await _pump(tester, const JobRequestDetailScreen());

      Finder action(String key) => find.descendant(
        of: find.byType(RecruitmentActions),
        matching: find.widgetWithText(AppButton, hiIN[key]!),
      );

      expect(action(TKeys.shortlist).hitTestable(), findsOneWidget);
      expect(action(TKeys.reject).hitTestable(), findsOneWidget);
      expect(action(TKeys.hire), findsNothing);
      await tester.tap(action(TKeys.shortlist));
      await tester.pumpAndSettle();
      expect(controller.shortlists, 1);
      expect(action(TKeys.hire).hitTestable(), findsOneWidget);
      expect(action(TKeys.shortlist), findsNothing);
      await tester.tap(action(TKeys.hire));
      await tester.pumpAndSettle();
      expect(controller.hires, 1);
      expect(action(TKeys.reject), findsNothing);
      expect(
        tester.widget<AppButton>(action(TKeys.statusHired)).onPressed,
        isNull,
      );

      controller.requirement.value = const UserRequirementModel(
        id: '42',
        status: 'pending',
        contactPhone: '+91 98765 43210',
        contactHidden: true,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppButton), findsNothing);
      expect(find.textContaining('98765 43210'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'application actions and résumé follow application context and visibility at 200% text',
    (tester) async {
      await _pump(
        tester,
        Scaffold(
          body: TextButton(
            onPressed: () => Get.toNamed(
              '/application-layout',
              arguments: {
                'fromSaved': true,
                'preview': {
                  'id': 21,
                  'full_name': 'लंबे पूरे नाम वाला एक उम्मीदवार',
                  'job_title': 'वरिष्ठ ग्राहक सहायता और संचालन समन्वयक',
                  'resume': {
                    'file_name': 'Candidate with a long résumé filename.pdf',
                  },
                  'status': 'applied',
                },
              },
            ),
            child: const Text('Open candidate'),
          ),
        ),
        pages: [
          GetPage(
            name: '/application-layout',
            page: () => const ApplicationDetailScreen(),
          ),
        ],
      );
      await tester.tap(find.text('Open candidate'));
      await tester.pumpAndSettle();

      final resume = find.byType(RecruitmentResumeAction);
      await Scrollable.ensureVisible(tester.element(resume), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(
        find.byTooltip(hiIN[TKeys.downloadResume]!).hitTestable(),
        findsOneWidget,
      );
      expect(find.byType(RecruitmentActions), findsNothing);

      final controller = Get.find<ApplicationDetailController>();
      controller.jobId = '12';
      controller.applicationId = '24';
      controller.appData.value = {
        ...controller.appData.value!,
        'status': 'applied',
      };
      await tester.pumpAndSettle();
      final shortlist = find.widgetWithText(AppButton, hiIN[TKeys.shortlist]!);
      expect(shortlist.hitTestable(), findsOneWidget);
      controller.appData.value = {
        ...controller.appData.value!,
        'status': 'shortlisted',
      };
      await tester.pumpAndSettle();
      expect(shortlist, findsNothing);
      expect(
        find.widgetWithText(AppButton, hiIN[TKeys.hire]!).hitTestable(),
        findsOneWidget,
      );

      controller.appData.value = {
        ...controller.appData.value!,
        'contact_hidden': true,
      };
      await tester.pumpAndSettle();
      expect(find.byType(RecruitmentActions), findsNothing);
      expect(resume, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  List<GetPage<dynamic>> pages = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 568);
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => GetMaterialApp(
        locale: const Locale('hi', 'IN'),
        translationsKeys: const {'hi_IN': hiIN, 'en_US': enUS},
        theme: AppThemes.lightTheme,
        getPages: pages,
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

class _RequestFixture extends EmployerJobRequestDetailController {
  int shortlists = 0;
  int hires = 0;

  @override
  Future<void> loadDetail({bool showLoading = true}) async => setSuccess();

  @override
  Future<void> shortlist() async {
    shortlists++;
    requirement.value = requirement.value!.copyWith(status: 'shortlisted');
  }

  @override
  Future<void> hire() async {
    hires++;
    requirement.value = requirement.value!.copyWith(status: 'hired');
  }
}
