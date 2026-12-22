import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/employer/localization/hi_IN.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/models/job_model.dart';
import 'package:ohoenokri/employer/modules/jobs/create_job_controller.dart';
import 'package:ohoenokri/employer/modules/jobs/screens/create_job_screen.dart';
import 'package:ohoenokri/employer/modules/main/main_controller.dart';
import 'package:ohoenokri/employer/repositories/job_repository.dart';
import 'package:ohoenokri/shared/app_screen_background.dart';

void main() {
  tearDown(() {
    Get.reset();
    Get.clearTranslations();
  });

  testWidgets('Create Job keeps field focus while scrolling and submits once', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 750);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final repository = _JobRepository('active');
    final controller = Get.put<CreateJobController>(
      _NewJobController(repository),
    );
    final main = Get.put<MainController>(_MainController()) as _MainController;

    await tester.pumpWidget(
      ScreenUtilInit(
        builder: (_, _) => const GetMaterialApp(home: CreateJobScreen()),
      ),
    );
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      appScreenBackground,
    );
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      Colors.white,
    );
    final titleInput = find.descendant(
      of: find.byType(TextFormField).first,
      matching: find.byType(TextField),
    );
    expect(
      tester.widget<TextField>(titleInput).decoration?.fillColor,
      appScreenBackground,
    );
    final formCard = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedSliver &&
          (widget.decoration as BoxDecoration).color == Colors.white,
    );
    expect(formCard, findsWidgets);

    final submit = find.widgetWithText(
      ElevatedButton,
      TKeys.createJob,
      skipOffstage: false,
    );
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repository.createCalls, 0);
    expect(find.text(TKeys.jobTitleRequired), findsOneWidget);

    final title = find.byType(TextFormField).first;
    await tester.enterText(title, 'Sales associate');
    await tester.pump();
    expect(controller.titleFocus.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);

    final viewport = find.byType(CustomScrollView);
    final scrollable = tester.state<ScrollableState>(
      find.descendant(of: viewport, matching: find.byType(Scrollable)).first,
    );
    final description = find.byType(TextFormField).at(1);
    controller.descriptionCtrl.text = List.filled(
      10,
      'Job description',
    ).join('\n');
    await tester.pump();

    await tester.dragFrom(tester.getCenter(description), const Offset(0, -250));
    await tester.pumpAndSettle();

    expect(scrollable.position.pixels, greaterThan(150));
    expect(controller.titleFocus.hasFocus, isTrue);
    expect(controller.descriptionCtrl.text, contains('Job description'));

    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();
    expect(controller.titleFocus.hasFocus, isFalse);
    expect(controller.isLoading, isTrue);
    expect(repository.createCalls, 1);

    await controller.submit();
    expect(repository.createCalls, 1);
    repository.createResponse.complete(
      const CommonResponseModel(
        success: true,
        message: 'Job created',
        data: JobModel(id: '43', companyId: '7', title: 'Sales associate'),
      ),
    );
    await tester.pumpAndSettle();
    expect(main.openedActiveJobs, isTrue);
    expect(tester.takeException(), isNull);
  });

  const scenarios = [
    (initial: 'inactive', selected: 'active', saved: 'active'),
    (initial: 'draft', selected: 'active', saved: 'active'),
    (initial: 'draft', selected: 'active', saved: 'draft'),
    (initial: 'active', selected: 'active', saved: 'active'),
  ];

  testWidgets(
    'Hindi category and status pickers remain reachable at 320 dp and 200% text',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final controller = Get.put<CreateJobController>(
        _EditController(_JobRepository('inactive'), 'inactive'),
      );
      const name = 'कार्यालय प्रशासन और ग्राहक सहायता सेवाएँ';
      controller.categories.addAll([
        {'id': 3, 'name': 'कार्यालय'},
        {'id': 8, 'name': name},
      ]);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => GetMaterialApp(
            locale: const Locale('hi', 'IN'),
            translationsKeys: const {'hi_IN': hiIN},
            home: const CreateJobScreen(),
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
      final category = find.text(hiIN[TKeys.selectCategory]!);
      await Scrollable.ensureVisible(tester.element(category), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(category);
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 230);
      await tester.pumpAndSettle();
      final picker = find.byType(BottomSheet);
      final search = find.descendant(
        of: picker,
        matching: find.byType(TextField),
      );
      await tester.enterText(search, 'सहायता');
      await tester.pumpAndSettle();
      final row = find.descendant(of: picker, matching: find.text(name));
      await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
      await tester.pumpAndSettle();
      expect(row.hitTestable(), findsOneWidget);
      await tester.tap(row);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(controller.catId, 8);

      final status = find.text(
        JobModel.postingStatusLabel('inactive'),
        skipOffstage: false,
      );
      await Scrollable.ensureVisible(tester.element(status), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(status);
      await tester.pumpAndSettle();
      final activate = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(JobModel.postingStatusLabel('active')),
      );
      await tester.ensureVisible(activate);
      await tester.pumpAndSettle();
      await tester.tap(activate);
      await tester.pumpAndSettle();
      expect(controller.selectedStatus.value, 'active');
      final update = find.widgetWithText(
        ElevatedButton,
        hiIN[TKeys.updateJob]!,
        skipOffstage: false,
      );
      await tester.ensureVisible(update);
      await tester.pumpAndSettle();
      expect(update.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  for (final scenario in scenarios) {
    testWidgets(
      'Edit Job requests ${scenario.selected} and checks ${scenario.saved}',
      (tester) async {
        final repository = _JobRepository(scenario.saved);
        final controller = _EditController(repository, scenario.initial);
        Get.put<CreateJobController>(controller);
        final main = _MainController();
        Get.put<MainController>(main);

        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => const GetMaterialApp(
              locale: Locale('en', 'US'),
              translationsKeys: {
                'en_US': {
                  TKeys.editJob: 'Edit Job',
                  TKeys.updateJob: 'Update Job',
                  TKeys.selectStatus: 'Select Status',
                  TKeys.statusDraft: 'Draft',
                  TKeys.jobInactive: 'Inactive',
                  TKeys.jobActive: 'Active',
                  TKeys.jobStatusMismatch:
                      'Server shows @actual instead of @requested.',
                  TKeys.publishedJobCannotBeDraft:
                      'Published jobs cannot become drafts.',
                },
              },
              home: CreateJobScreen(),
            ),
          ),
        );

        final picker = find.text(
          JobModel.postingStatusLabel(scenario.initial),
          skipOffstage: false,
        );
        await tester.ensureVisible(picker);
        await tester.pumpAndSettle();
        await tester.tap(picker);
        await tester.pumpAndSettle();
        final choice = find.text(
          JobModel.postingStatusLabel(scenario.selected),
        );
        if (scenario.initial == 'active') {
          expect(find.text('Draft'), findsNothing);
          expect(controller.error, 'Published jobs cannot become drafts.');
          controller.selectPostingStatus('draft');
          expect(controller.selectedStatus.value, 'active');
        } else {
          final draftOptions = find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Draft'),
          );
          expect(
            draftOptions,
            scenario.initial == 'draft' ? findsOneWidget : findsNothing,
          );
          await tester.tap(choice);
          await tester.pumpAndSettle();
          expect(choice, findsOneWidget);
        }

        final update = find.text('Update Job', skipOffstage: false);
        await tester.ensureVisible(update);
        await tester.pumpAndSettle();
        await tester.tap(update);
        await tester.pumpAndSettle();

        expect(repository.jobId, '42');
        if (scenario.initial == 'active') {
          expect(repository.payload?.containsKey('status'), isFalse);
          expect(repository.payload?.containsKey('is_active'), isFalse);
          expect(main.openedActiveJobs, isTrue);
          return;
        }
        expect(repository.payload?['status'], scenario.selected);
        expect(repository.payload?['is_active'], isTrue);
        if (scenario.saved == scenario.selected) {
          expect(main.openedActiveJobs, scenario.saved == 'active');
          expect(main.savedId, '42');
          expect(controller.error, isNull);
        } else {
          expect(main.savedId, isNull);
          expect(controller.error, 'Server shows Draft instead of Active.');
        }
      },
    );
  }
}

class _NewJobController extends CreateJobController {
  _NewJobController(JobRepository repository) : super(repository: repository);

  @override
  void onInit() {
    catId = 3;
    salaryMinCtrl.text = '45000';
    salaryMaxCtrl.text = '50000';
  }
}

class _EditController extends CreateJobController {
  _EditController(JobRepository repository, this.initialStatus)
    : super(repository: repository);

  final String initialStatus;
  String? error;

  @override
  void showError(String message) => error = message;

  @override
  void onInit() {
    isEditMode = true;
    editJobId = '42';
    selectedStatus.value = initialStatus;
    catId = 3;
    titleCtrl.text = 'Sales associate';
    salaryMinCtrl.text = '45000';
    salaryMaxCtrl.text = '50000';
  }
}

class _MainController extends MainController {
  bool? openedActiveJobs;
  String? savedId;

  @override
  void onInit() {}

  @override
  void showSavedJob({
    required String status,
    JobModel? createdJob,
    String? savedJobId,
  }) {
    openedActiveJobs = status == 'active';
    savedId = savedJobId;
  }

  @override
  void showSuccess(String message) {}
}

class _JobRepository extends JobRepository {
  _JobRepository(this.savedStatus);

  final String savedStatus;
  final createResponse = Completer<CommonResponseModel<JobModel>>();
  int createCalls = 0;
  String? jobId;
  Map<String, dynamic>? payload;

  @override
  Future<CommonResponseModel<JobModel>> createJob(Map<String, dynamic> data) {
    createCalls++;
    payload = data;
    return createResponse.future;
  }

  @override
  Future<CommonResponseModel<JobModel>> updateJobById(
    String id,
    Map<String, dynamic> data,
  ) async {
    jobId = id;
    payload = data;
    return CommonResponseModel(
      success: true,
      message: 'Job updated',
      data: JobModel.fromJson({
        'id': id,
        'title': data['title'],
        'status': savedStatus,
        'is_active': savedStatus == 'active',
      }),
    );
  }
}
