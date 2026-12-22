import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/home_controller.dart';
import 'package:ohoenokri/app/controllers/localization_controller.dart';
import 'package:ohoenokri/app/controllers/my_job_requests_controller.dart';
import 'package:ohoenokri/app/controllers/my_jobs_controller.dart';
import 'package:ohoenokri/app/controllers/notification_controller.dart';
import 'package:ohoenokri/app/controllers/search_jobs_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/job_category_model.dart';
import 'package:ohoenokri/app/data/location_models.dart';
import 'package:ohoenokri/app/services/app_settings_service.dart';
import 'package:ohoenokri/app/utils/keyboard_dismiss_observer.dart';
import 'package:ohoenokri/app/views/home/home_tab.dart';
import 'package:ohoenokri/app/views/home_view.dart';
import 'package:ohoenokri/app/views/search/search_view.dart';
import 'package:ohoenokri/app/widgets/bottom_nav_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Poppins');
    font.addFont(rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    font.addFont(rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    await font.load();
  });

  setUp(() {
    Get.put(AppSettingsService()).secondaryColor.value = const Color(0xFFCC4617);
  });

  const searchPlaceholder = 'Job / post or city (e.g. Waiter, Mumbai)';
  final viewports = [
    (size: const Size(320, 568), scale: 1.0),
    (size: const Size(360, 640), scale: 1.3),
    (size: const Size(375, 667), scale: 1.0),
    (size: const Size(390, 844), scale: 1.0),
    (size: const Size(412, 915), scale: 1.0),
    (size: const Size(430, 932), scale: 2.0),
    (size: const Size(844, 390), scale: 1.5),
  ];

  for (final viewport in viewports) {
    testWidgets('Home fits ${viewport.size} at ${viewport.scale}x text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = viewport.size;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.reset);
      addTearDown(Get.reset);

      final home = Get.put<HomeController>(_LayoutHomeController());
      home.userName.value = 'Anurag Gupta';
      home.isProfileComplete.value = true;
      home.isBannerLoading.value = false;
      home.isCategoriesLoading.value = false;
      home.applyCategories([
        JobCategory.fromJson({'id': 1, 'name': 'Medical / Hospital'}),
        JobCategory.fromJson({'id': 2, 'name': 'Computer / IT'}),
      ]);
      Get.put<LocalizationController>(_LayoutLocalizationController());
      Get.put<NotificationController>(_LayoutNotificationController())
          .unreadCount.value = 8;
      Get.put<MyJobsController>(_LayoutMyJobsController());
      final api = _RecordingSearchApi();
      final search = Get.put<SearchJobsController>(_LayoutSearchController(api));
      search.selectedCity.value = const CityItem(id: 1, name: 'Bhopal');

      final selectedTabs = <int>[];
      await tester.pumpWidget(
        GetMaterialApp(
          theme: ThemeData(fontFamily: 'Poppins'),
          locale: const Locale('en', 'US'),
          translationsKeys: const {
            'en_US': {
              'home_hero_title': 'Find your next opportunity',
              'home_what_job': 'What job?',
              'search_keyword_placeholder': searchPlaceholder,
            },
          },
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(viewport.scale),
            ),
            child: child!,
          ),
          home: Scaffold(
            extendBody: true,
            body: Obx(
              () => home.tabIndex.value == 0
                  ? const HomeTab()
                  : const SearchView(embedded: true),
            ),
            bottomNavigationBar: CurvedBottomNavBar(
              currentIndex: 0,
              onTap: selectedTabs.add,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Anurag Gupta'), findsOneWidget);
      final heading = find.text('Find your next opportunity');
      expect(tester.widget<Text>(heading).maxLines, 1);
      expect(
        tester.renderObject<RenderParagraph>(heading).didExceedMaxLines,
        isFalse,
      );
      final headingBounds = tester.getRect(heading);
      expect(headingBounds.left, greaterThanOrEqualTo(16));
      expect(
        headingBounds.right,
        lessThanOrEqualTo(viewport.size.width - 16 + 0.01),
      );

      final scrollView = find.byType(CustomScrollView).first;
      final searchBar = find.text(searchPlaceholder);
      await tester.dragUntilVisible(searchBar, scrollView, const Offset(0, -120));
      final searchButton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('home_search_button'),
          matching: find.byWidgetPredicate((widget) => widget is ElevatedButton),
        ),
      );
      expect(
        searchButton.style?.backgroundColor?.resolve({}),
        AppSettingsService.to.secondaryColor.value,
      );
      final input = find.ancestor(of: searchBar, matching: find.byType(Ink)).first;
      final inputRow = find.ancestor(of: searchBar, matching: find.byType(Row)).first;
      final searchIcon = find.descendant(
        of: inputRow,
        matching: find.byIcon(Icons.search_rounded),
      );
      final filterIcon = find.byIcon(Icons.tune_rounded);
      final inputBounds = tester.getRect(input);
      expect(
        tester.getBottomLeft(find.text('What job?')).dy,
        lessThan(inputBounds.top),
      );
      expect(tester.getSize(input).height, 48);
      expect(tester.widget<Text>(searchBar).maxLines, 1);
      expect(
        tester.renderObject<RenderParagraph>(searchBar).didExceedMaxLines,
        isFalse,
      );
      expect(inputBounds.width, greaterThan(2 * 48));
      expect(tester.getCenter(searchIcon).dy, closeTo(inputBounds.center.dy, 0.01));
      expect(tester.getCenter(filterIcon).dy, closeTo(inputBounds.center.dy, 0.01));
      expect(tester.getSize(find.byTooltip('filter')).width, greaterThanOrEqualTo(48));
      expect(find.text('Bhopal'), findsNothing);
      expect(find.text('select_city'), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      expect(tester.testTextInput.isVisible, isFalse);
      expect(tester.takeException(), isNull);

      const categoryName = 'Medical / Hospital';
      final categoryTitle = find.text(categoryName);
      await tester.dragUntilVisible(categoryTitle, scrollView, const Offset(0, -120));
      final paragraph = tester.renderObject<RenderParagraph>(categoryTitle);
      expect(paragraph.didExceedMaxLines, isFalse);
      final lastLetter = paragraph.getBoxesForSelection(
        const TextSelection(
          baseOffset: categoryName.length - 1,
          extentOffset: categoryName.length,
        ),
      );
      expect(lastLetter, isNotEmpty);
      expect(
        paragraph.size.height,
        greaterThanOrEqualTo(paragraph.getMaxIntrinsicHeight(paragraph.size.width)),
      );
      expect(find.text('new_jobs_count'), findsOneWidget);

      final about = find.text('about_oho_title');
      await tester.dragUntilVisible(about, scrollView, const Offset(0, -160));
      final scrollable = find.descendant(of: scrollView, matching: find.byType(Scrollable)).first;
      final position = tester.state<ScrollableState>(scrollable).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pump(const Duration(milliseconds: 350));
      final nav = find.byType(CurvedBottomNavBar);
      final navTop = tester.getTopLeft(nav).dy;
      final bottomFeature = find.text('safe_secure_desc');
      expect(tester.getBottomLeft(bottomFeature).dy, lessThan(navTop));

      final labels = ['nav_home', 'nav_search', 'nav_job_request', 'nav_my_jobs',
        'nav_account'];
      for (final label in labels) {
        await tester.tap(find.descendant(of: nav, matching: find.text(label)));
      }
      expect(selectedTabs, [0, 1, 2, 3, 4]);

      await Scrollable.ensureVisible(tester.element(searchBar), alignment: 0.3);
      await tester.pumpAndSettle();
      expect(searchBar.hitTestable(), findsOneWidget);
      expect(home.tabIndex.value, 0);
      expect(api.requests, isEmpty);
      await tester.tap(searchBar);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      expect(home.tabIndex.value, 1);
      expect(find.byType(SearchView), findsOneWidget);
      expect(find.byType(EditableText), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Bhopal'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(search.searchFocus.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
      expect(api.requests, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('Bottom navigation focuses the existing Search input', (tester) async {
    addTearDown(Get.reset);
    final home = Get.put<HomeController>(_LayoutHomeController());
    home.isProfileComplete.value = true;
    home.isBannerLoading.value = false;
    home.isCategoriesLoading.value = false;
    Get.put<LocalizationController>(_LayoutLocalizationController());
    Get.put<NotificationController>(_LayoutNotificationController());
    Get.put<MyJobsController>(_LayoutMyJobsController());
    Get.put<MyJobRequestsController>(_LayoutMyJobRequestsController());
    final api = _RecordingSearchApi();
    final search = Get.put<SearchJobsController>(_LayoutSearchController(api));

    await tester.pumpWidget(
      GetMaterialApp(
        navigatorObservers: [KeyboardDismissObserver()],
        home: const HomeView(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    final filterButton = find.byTooltip('filter');
    await Scrollable.ensureVisible(tester.element(filterButton), alignment: 0.3);
    await tester.pumpAndSettle();
    await tester.tap(filterButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('preferred_job_category'), findsOneWidget);
    expect(find.text('apply_filter'), findsWidgets);
    expect(home.tabIndex.value, 0);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('nav_search'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));

    expect(home.tabIndex.value, 1);
    expect(find.byType(SearchView), findsOneWidget);
    expect(search.searchFocus.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
    expect(api.requests, isEmpty);

    tester.testTextInput.enterText('Nurse');
    await tester.pump();
    expect(search.searchCtrl.text, 'Nurse');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(
      api.requests.map((request) => Uri.parse(request).queryParameters['search']),
      contains('Nurse'),
    );

    final requestCount = api.requests.length;
    search.searchCtrl.selection = const TextSelection.collapsed(offset: 0);
    await tester.pump(const Duration(milliseconds: 500));
    expect(api.requests, hasLength(requestCount));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _LayoutHomeController extends HomeController {
  @override
  int newJobsCountForCategory(int categoryId) {
    final count = super.newJobsCountForCategory(categoryId);
    return categoryId == 1 ? 1 : count;
  }

  @override
  // The layout fixture supplies data without starting controller services.
  // ignore: must_call_super
  void onInit() {}
}

class _LayoutLocalizationController extends LocalizationController {
  @override
  // The layout fixture supplies data without starting controller services.
  // ignore: must_call_super
  void onInit() {}
}

class _LayoutNotificationController extends NotificationController {
  @override
  // The layout fixture supplies data without starting controller services.
  // ignore: must_call_super
  void onInit() {}
}

class _LayoutMyJobsController extends MyJobsController {
  @override
  // The layout fixture supplies data without starting controller services.
  // ignore: must_call_super
  void onInit() {}
}

class _LayoutMyJobRequestsController extends MyJobRequestsController {
  @override
  // The layout fixture avoids loading requests.
  // ignore: must_call_super
  void onInit() {}
}

class _LayoutSearchController extends SearchJobsController {
  _LayoutSearchController(ApiService api) : super(apiService: api);

  @override
  Future<void> loadCities() async {}
}

class _RecordingSearchApi implements ApiService {
  final requests = <String>[];

  @override
  Future<dynamic> getAuth(String endpoint) async {
    requests.add(endpoint);
    return {'success': true, 'data': {'items': []}};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
