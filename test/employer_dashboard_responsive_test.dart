import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/localization_controller.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/employer/controllers/language_controller.dart';
import 'package:ohoenokri/employer/localization/en_US.dart';
import 'package:ohoenokri/employer/localization/hi_IN.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/models/job_model.dart';
import 'package:ohoenokri/employer/models/notification_model.dart';
import 'package:ohoenokri/employer/models/user_requirement_model.dart';
import 'package:ohoenokri/employer/modules/dashboard/dashboard_controller.dart';
import 'package:ohoenokri/employer/modules/job_requests/job_requests_controller.dart';
import 'package:ohoenokri/employer/modules/job_requests/widgets/job_request_card_widget.dart';
import 'package:ohoenokri/employer/modules/jobs/jobs_controller.dart';
import 'package:ohoenokri/employer/modules/main/main_controller.dart';
import 'package:ohoenokri/employer/modules/main/main_screen.dart';
import 'package:ohoenokri/employer/modules/profile/profile_controller.dart';
import 'package:ohoenokri/employer/modules/profile/profile_screen.dart';
import 'package:ohoenokri/employer/routes/app_routes.dart';
import 'package:ohoenokri/employer/theme/app_sizes.dart';
import 'package:ohoenokri/employer/widgets/common_dialog.dart';

const _activeJobTitle = 'Senior Customer Support and Operations Coordinator';
const _inactiveJobTitle = 'Inventory Supervisor';
const _candidateName = 'Candidate with a long full name';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final font = FontLoader('Poppins')
      ..addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  for (final (locale, size, scale, bottomInset, consumedPadding) in [
    (const Locale('en', 'US'), const Size(390, 844), 1.0, 24.0, false),
    (const Locale('en', 'US'), const Size(360, 800), 2.0, 48.0, false),
    (const Locale('hi', 'IN'), const Size(375, 812), 1.0, 34.0, false),
    (const Locale('hi', 'IN'), const Size(412, 915), 1.65, 24.0, false),
    (const Locale('hi', 'IN'), const Size(320, 568), 1.65, 48.0, true),
    (const Locale('hi', 'IN'), const Size(430, 932), 2.0, 48.0, false),
    (const Locale('hi', 'IN'), const Size(320, 700), 2.0, 24.0, false),
    (const Locale('en', 'US'), const Size(640, 420), 2.0, 24.0, false),
    (const Locale('en', 'US'), const Size(720, 950), 1.0, 24.0, false),
    (const Locale('hi', 'IN'), const Size(1024, 900), 2.0, 24.0, false),
  ]) {
    testWidgets(
      'Employer dashboard and drawer fit $locale at $size, ${scale}x',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.view.padding = FakeViewPadding(
          top: 24,
          bottom: consumedPadding ? 0 : bottomInset,
        );
        tester.view.viewPadding = FakeViewPadding(top: 24, bottom: bottomInset);
        addTearDown(tester.view.reset);
        addTearDown(Get.reset);

        final dashboard =
            Get.put<DashboardController>(_Dashboard()) as _Dashboard;
        final requests =
            Get.put<JobRequestsController>(_Requests()) as _Requests;
        final main = Get.put<MainController>(_Main()) as _Main;
        final jobs = Get.put<JobsController>(_Jobs());
        Get.put<ProfileController>(_Profile());
        Get.put<LocalizationController>(_Localization()).currentLanguage.value =
            locale.languageCode;
        Get.put(LanguageController());
        final labels = locale.languageCode == 'en' ? enUS : hiIN;
        String label(String key) => labels[key]!;

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => GetMaterialApp(
              locale: locale,
              translationsKeys: const {'en_US': enUS, 'hi_IN': hiIN},
              theme: AppThemes.buildLightTheme(
                const Color(0xFF095BAC),
                Colors.white,
              ),
              getPages: [
                GetPage(
                  name: AppRoutes.notifications,
                  page: () => const Scaffold(),
                ),
                GetPage(
                  name: AppRoutes.jobRequestDetail,
                  page: () => const Scaffold(),
                ),
              ],
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const MainScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip(label(TKeys.viewProfile)));
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);
        Get.back<void>();
        await tester.pumpAndSettle();

        final menu = find.byTooltip(label(TKeys.more));
        final refresh = find.byTooltip(label(TKeys.refreshDashboard));
        await tester.tap(find.byTooltip(label(TKeys.notifications)));
        await tester.pumpAndSettle();
        expect(Get.currentRoute, AppRoutes.notifications);
        Get.back<void>();
        await tester.pumpAndSettle();
        final home = find.byKey(
          const PageStorageKey<String>('employer_home_scroll'),
        );
        expect(
          tester.getSize(home).width,
          lessThanOrEqualTo(AppSizes.homeContentWidth),
        );
        final scrollable = find
            .descendant(of: home, matching: find.byType(Scrollable))
            .first;
        Future<void> reveal(Finder finder) async {
          await tester.scrollUntilVisible(finder, 170, scrollable: scrollable);
          await Scrollable.ensureVisible(
            tester.element(finder),
            alignment: 0.35,
          );
          await tester.pumpAndSettle();
          expect(finder.hitTestable(), findsOneWidget);
        }

        final statsHeading = find.descendant(
          of: home,
          matching: find.text(label(TKeys.dashboard)),
        );
        await reveal(refresh);
        expect(
          tester.getCenter(refresh).dy,
          closeTo(tester.getCenter(statsHeading).dy, 1),
        );
        expect(
          tester.getCenter(refresh).dy,
          greaterThan(tester.getCenter(menu).dy),
        );
        await tester.tap(refresh);
        await tester.pumpAndSettle();
        expect(dashboard.refreshes, 1);
        expect(requests.refreshes, 1);

        tester.state<ScrollableState>(scrollable).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.drag(home, const Offset(0, 250));
        await tester.pumpAndSettle();
        expect(dashboard.refreshes, 2);
        expect(requests.refreshes, 2);

        final statsGrid = find.byKey(
          const ValueKey('employer_dashboard_stats'),
        );
        await tester.scrollUntilVisible(statsGrid, 140, scrollable: scrollable);
        final metricCards = find.descendant(
          of: statsGrid,
          matching: find.byType(InkWell),
        );
        expect(metricCards, findsNWidgets(4));
        final cardBounds = List.generate(
          4,
          (index) => tester.getRect(metricCards.at(index)),
        );
        expect(
          cardBounds
              .where((bounds) => bounds.top == cardBounds.first.top)
              .length,
          2,
        );
        for (final (index, icon) in [
          Icons.work_outline_rounded,
          Icons.pause_rounded,
          Icons.group_outlined,
          Icons.how_to_reg_outlined,
        ].indexed) {
          final cardIcon = find.descendant(
            of: metricCards.at(index),
            matching: find.byIcon(icon),
          );
          expect(tester.widget<Icon>(cardIcon).color, Colors.white);
          expect(
            cardBounds[index].width,
            closeTo(cardBounds.first.width, 0.01),
          );
          expect(
            cardBounds[index].height,
            closeTo(cardBounds.first.height, 0.01),
          );
          final card = metricCards.at(index);
          expect(
            find.descendant(
              of: card,
              matching: find.text(index == 3 ? '12' : '1'),
            ),
            findsOneWidget,
          );
          await reveal(card);
          await tester.tap(card);
          expect(jobs.pendingJobsSubTab, index);
          expect(main.requestedTab, 1);
        }

        final postButton = find.ancestor(
          of: find.text(label(TKeys.postNewJobTitle)),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        );
        final create = find.byTooltip(label(TKeys.postNewJobTitle));
        final navigation = tester
            .widgetList<Scaffold>(find.byType(Scaffold))
            .firstWhere((scaffold) => scaffold.bottomNavigationBar != null)
            .bottomNavigationBar!;
        final navigationBar = find.byWidget(navigation);
        for (final control in [
          create,
          find.descendant(
            of: navigationBar,
            matching: find.text(label(TKeys.home)),
          ),
          find.descendant(
            of: navigationBar,
            matching: find.text(label(TKeys.myJobs)),
          ),
        ]) {
          expect(control.hitTestable(), findsOneWidget);
          expect(
            tester.getBottomLeft(control).dy,
            lessThanOrEqualTo(size.height - bottomInset),
          );
        }
        await tester.tap(create);
        expect(main.createActions, 1);
        for (final (index, key) in [TKeys.home, TKeys.myJobs].indexed) {
          await tester.tap(
            find.descendant(of: navigationBar, matching: find.text(label(key))),
          );
          expect(main.requestedTab, index);
        }
        tester.state<ScrollableState>(scrollable).position.jumpTo(0);
        await tester.pumpAndSettle();
        await reveal(postButton);
        await tester.tap(postButton);
        expect(main.createActions, 2);

        final inactive = find.byKey(
          const ValueKey('employer_home_jobs_inactive'),
        );
        await reveal(inactive);
        await tester.tap(inactive);
        await tester.pumpAndSettle();
        expect(dashboard.homeJobsTab.value, 'inactive');
        final seeMore = find
            .widgetWithText(TextButton, label(TKeys.seeMore))
            .first;
        await reveal(seeMore);
        await tester.tap(seeMore);
        expect(jobs.pendingJobsSubTab, 1);
        expect(main.requestedTab, 1);
        await reveal(find.text(_inactiveJobTitle));
        final statusSwitch = find.byType(Switch);
        await reveal(statusSwitch);
        await tester.tap(statusSwitch);
        await tester.pumpAndSettle();
        expect(dashboard.toggled, ('2', false));

        await reveal(find.text(_candidateName));
        expect(
          tester
              .widget<JobRequestCardWidget>(
                find.ancestor(
                  of: find.text(_candidateName),
                  matching: find.byType(JobRequestCardWidget),
                ),
              )
              .compact,
          isTrue,
        );
        await tester.tap(find.text(_candidateName));
        await tester.pumpAndSettle();
        expect(Get.currentRoute, AppRoutes.jobRequestDetail);
        expect((Get.arguments as Map)['id'], 'candidate-1');
        Get.back<void>();
        await tester.pumpAndSettle();

        await reveal(find.text(label(TKeys.aboutUs)));
        expect(tester.takeException(), isNull);

        await tester.tap(menu);
        await tester.pumpAndSettle();
        final drawer = find.byType(Drawer);
        expect(drawer, findsOneWidget);
        expect(
          find.descendant(
            of: drawer,
            matching: find.text(dashboard.displayName),
          ),
          findsOneWidget,
        );
        final homeTile = find.descendant(
          of: drawer,
          matching: find.widgetWithText(ListTile, label(TKeys.home)),
        );
        final scroll = find.descendant(
          of: drawer,
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(homeTile, 100, scrollable: scroll);
        expect(tester.widget<ListTile>(homeTile).selected, isTrue);
        final logout = find.descendant(
          of: drawer,
          matching: find.text(label(TKeys.logout)),
        );
        await tester.scrollUntilVisible(
          find.text(label(TKeys.termsConditions)),
          150,
          scrollable: scroll,
        );
        expect(logout.hitTestable(), findsOneWidget);
        await tester.tap(logout);
        await tester.pumpAndSettle();
        expect(find.byType(AppCommonDialog), findsOneWidget);
        await tester.ensureVisible(find.text(label(TKeys.cancel)));
        await tester.tap(find.text(label(TKeys.cancel)));
        await tester.pumpAndSettle();
        expect(find.byType(Drawer), findsNothing);

        final dashboardRoute = Get.currentRoute;
        final english = find.widgetWithText(
          CheckedPopupMenuItem<Locale>,
          label(TKeys.english),
        );
        final hindi = find.widgetWithText(
          CheckedPopupMenuItem<Locale>,
          label(TKeys.hindi),
        );
        final languageButton = find.byTooltip(label(TKeys.language));
        final buttonBottom = tester.getBottomLeft(languageButton).dy;
        await tester.tap(languageButton);
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(english).dy,
          greaterThanOrEqualTo(buttonBottom),
        );
        expect(
          tester.widget<CheckedPopupMenuItem<Locale>>(english).checked,
          locale.languageCode == 'en',
        );
        expect(
          tester.widget<CheckedPopupMenuItem<Locale>>(hindi).checked,
          locale.languageCode == 'hi',
        );
        await tester.tap(locale.languageCode == 'en' ? hindi : english);
        await tester.pumpAndSettle();
        final nextLocale = locale.languageCode == 'en'
            ? const Locale('hi', 'IN')
            : const Locale('en', 'US');
        expect(LanguageController.to.locale, nextLocale);
        expect(Get.currentRoute, dashboardRoute);
        expect(english, findsNothing);
        expect(hindi, findsNothing);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  }
}

class _Localization extends LocalizationController {
  @override
  Future<void> setLanguage(String language) async {
    currentLanguage.value = language;
    Get.locale = Locale(language, language == 'hi' ? 'IN' : 'US');
  }
}

class _Dashboard extends DashboardController {
  @override
  Future<void> loadEmployerAbout() async {}

  var refreshes = 0;
  (String, bool)? toggled;

  final _fixtureStats = const DashboardModel(
    totalActiveJobs: 1,
    totalInactiveJobs: 1,
    totalUserRequestedJobs: 1,
    totalHiredStaff: 12,
  ).obs;

  @override
  DashboardModel? get stats => _fixtureStats.value;

  @override
  String get displayName {
    return employerData?['display_name'] as String? ??
        'Akash Recruiting Services';
  }

  @override
  void onInit() {
    isActiveCountLoading.value = false;
    isInactiveCountLoading.value = false;
    isRequestsCountLoading.value = false;
    isHiredCountLoading.value = false;
    activeJobs.add({
      'id': '1',
      'title': _activeJobTitle,
      'status': 'active',
      'category_tag': 'Customer Service',
      'company_name': 'Akash Recruiting Services',
      'location_display': 'Bhopal, Madhya Pradesh',
      'salary_display': '20,000 – 25,000',
      'applications_count': 3,
    });
    inactiveJobs.add({
      'id': '2',
      'title': _inactiveJobTitle,
      'status': 'inactive',
      'company_name': 'Akash Recruiting Services',
    });
    setSuccess();
  }

  @override
  Future<void> loadDashboard({bool showLoading = true}) async {
    refreshes++;
  }

  @override
  Future<void> setHomeJobsTab(String tab) async {
    homeJobsTab.value = tab;
  }

  @override
  Future<void> toggleJobStatus(String jobId, bool currentlyActive) async {
    toggled = (jobId, currentlyActive);
  }
}

class _Requests extends JobRequestsController {
  var refreshes = 0;

  @override
  void onInit() {
    super.onInit();
    requests.add(
      const UserRequirementModel(
        id: 'candidate-1',
        userName: _candidateName,
        category: 'Customer service and office administration',
        cityName: 'Bhopal',
        stateName: 'Madhya Pradesh',
        experienceLabel: '3 years of experience',
        jobDetails: 'Customer support, reporting, and office administration',
        status: 'shortlisted',
      ),
    );
    setSuccess();
  }

  @override
  Future<void> ensureLoaded() async {}

  @override
  Future<void> loadRequests({
    bool refresh = true,
    bool showLoading = true,
  }) async {
    refreshes++;
  }
}

class _Main extends MainController {
  var createActions = 0;
  int? requestedTab;

  @override
  void onInit() {}

  @override
  void changeTab(int index) => requestedTab = index;

  @override
  void openCreateJobSheet(BuildContext context) {
    createActions++;
  }
}

class _Jobs extends JobsController {
  @override
  Future<void> loadJobs({
    bool refresh = true,
    bool showLoading = true,
    bool afterSave = false,
    JobModel? createdJob,
    String? savedJobId,
  }) async {}
}

class _Profile extends ProfileController {
  @override
  Future<void> loadProfile({bool showLoading = true}) async {}
}
