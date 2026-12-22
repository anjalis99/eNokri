import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/controllers/search_jobs_controller.dart';
import 'package:ohoenokri/app/data/api_service.dart';
import 'package:ohoenokri/app/data/location_models.dart';
import 'package:ohoenokri/app/views/search/search_view.dart';
import 'package:ohoenokri/app/widgets/bottom_nav_bar.dart';

const _searchPlaceholder = 'Job / post or city (e.g. Waiter, Mumbai)';

void main() {
  const sizes = [
    (Size(320, 568), 1.0),
    (Size(390, 844), 1.0),
    (Size(430, 932), 2.0),
    (Size(844, 390), 1.5),
  ];

  for (final (size, scale) in sizes) {
    testWidgets('Search fits $size at ${scale}x text', (tester) async {
      await _openSearch(tester, size, scale);
      final hint = find.text(_searchPlaceholder);
      final input = find.byType(TextField);
      expect(tester.widget<Text>(hint).maxLines, 1);
      expect(
        tester.getRect(hint).right,
        lessThanOrEqualTo(tester.getRect(input).right + 0.01),
      );
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final nav = find.byType(CurvedBottomNavBar);
      expect(
        tester.getBottomLeft(find.text('search_start_title')).dy,
        lessThan(tester.getTopLeft(nav).dy),
      );
      expect(tester.widget<CurvedBottomNavBar>(nav).currentIndex, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('City and keyword combine, with results and retry', (
    tester,
  ) async {
    final api = await _openSearch(tester, const Size(390, 844), 1.0);
    expect(find.text('search_browse_categories'), findsNothing);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(api.requests, isEmpty);
    await tester.tap(find.widgetWithText(TextButton, 'select_city'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(Get.find<SearchJobsController>().availableCities.length, 2);
    expect(find.widgetWithText(ListTile, 'Bhopal'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Bhopal'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final input = find.byType(TextField);
    final placeholderHeight = tester.getSize(input).height;
    await tester.enterText(input, 'Nurse');
    await tester.pumpAndSettle();
    expect(tester.getSize(input).height, placeholderHeight);
    api.pending = Completer<dynamic>();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(api.requests.last.path, '/jobs/filters');
    expect(api.requests.last.queryParameters, containsPair('city_id', '5'));
    expect(api.requests.last.queryParameters.containsKey('parent_category_id'), isFalse);
    expect(api.requests.last.queryParameters, containsPair('search', 'Nurse'));

    api.pending!.complete({
      'success': true,
      'data': {
        'items': [
          {'id': 1, 'title': 'Bhopal Nurse', 'city_id': 5, 'city_name': 'Bhopal'},
          {'id': 2, 'title': 'Indore Nurse', 'city_id': 6, 'city_name': 'Indore'},
        ],
      },
    });
    api.pending = null;
    await tester.pumpAndSettle();
    expect(find.text('Bhopal Nurse'), findsOneWidget);
    expect(find.text('Indore Nurse'), findsNothing);

    await tester.tap(find.text('Bhopal', findRichText: true).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indore'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.requests.last.queryParameters, containsPair('city_id', '6'));
    expect(find.text('no_jobs_available_in_city'), findsOneWidget);

    api.fail = true;
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.text('jobs_load_failed'), findsOneWidget);
    api.fail = false;
    final retry = find.text('retry_fetch');
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(retry).dy,
      lessThan(tester.getTopLeft(find.byType(CurvedBottomNavBar)).dy),
    );
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('no_jobs_available_in_city'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<_SearchApi> _openSearch(WidgetTester tester, Size size, double scale) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.reset);
  addTearDown(Get.reset);
  final api = _SearchApi();
  final controller = Get.put<SearchJobsController>(_FixtureSearchController(api));
  controller.setSearchTabActive(true);

  await tester.pumpWidget(
    GetMaterialApp(
      locale: const Locale('en', 'US'),
      translationsKeys: const {
        'en_US': {'search_keyword_placeholder': _searchPlaceholder},
      },
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        extendBody: true,
        body: const SearchView(embedded: true),
        bottomNavigationBar: CurvedBottomNavBar(currentIndex: 1, onTap: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

class _FixtureSearchController extends SearchJobsController {
  _FixtureSearchController(_SearchApi api) : super(apiService: api);

  @override
  Future<void> loadCities() async {
    availableCities.assignAll(const [
      CityItem(id: 5, name: 'Bhopal'),
      CityItem(id: 6, name: 'Indore'),
    ]);
  }
}

class _SearchApi implements ApiService {
  final List<Uri> requests = [];
  Completer<dynamic>? pending;
  bool fail = false;

  @override
  Future<dynamic> getAuth(String endpoint) async {
    requests.add(Uri.parse(endpoint));
    if (pending case final response?) return response.future;
    return {
      'success': !fail,
      'data': {'items': []},
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
