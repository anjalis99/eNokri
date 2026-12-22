import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/employer/localization/en_US.dart';
import 'package:ohoenokri/employer/models/common_response_model.dart';
import 'package:ohoenokri/employer/modules/profile/screens/hr_info_screen.dart';
import 'package:ohoenokri/employer/repositories/profile_repository.dart';

void main() {
  for (final persists in [true, false]) {
    testWidgets('HR details save verifies persistence ($persists)', (
      tester,
    ) async {
      addTearDown(Get.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.reset);
      final repository = _HrRepository(persists);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => GetMaterialApp(
            locale: const Locale('en', 'US'),
            translationsKeys: const {'en_US': enUS},
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: Scaffold(
              body: TextButton(
                onPressed: () => Get.to<void>(
                  () => const HrInfoScreen(),
                  binding: BindingsBuilder(() {
                    Get.put(HrInfoController(repository: repository));
                  }),
                ),
                child: const Text('Open HR'),
              ),
            ),
          ),
        ),
      );

      Future<void> openHr() async {
        await tester.tap(find.text('Open HR'));
        await tester.pumpAndSettle();
      }

      final fields = find.byType(TextFormField);
      await openHr();
      expect(find.text('Previous HR'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      await tester.ensureVisible(fields.at(0));
      await tester.enterText(fields.at(0), 'New HR');
      await tester.ensureVisible(fields.at(1));
      await tester.enterText(fields.at(1), '9876543211');
      await tester.ensureVisible(fields.at(2));
      await tester.enterText(fields.at(2), 'new@example.com');
      await tester.pumpAndSettle();
      expect(find.text('Update').hitTestable(), findsOneWidget);
      expect(tester.getBottomLeft(find.text('Update')).dy, lessThan(328));
      await tester.tap(find.text('Update'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(repository.submitted, {
        'hr_name': 'New HR',
        'hr_mobile': '9876543211',
        'hr_email': 'new@example.com',
      });
      expect(repository.reads, 2);

      if (persists) {
        expect(find.text('Open HR'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await openHr();
        expect(find.text('New HR'), findsOneWidget);
        expect(find.text('9876543211'), findsOneWidget);
        expect(find.text('new@example.com'), findsOneWidget);
      } else {
        expect(find.text('Update'), findsOneWidget);
        expect(find.text('New HR'), findsOneWidget);
      }
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  }
}

class _HrRepository extends ProfileRepository {
  _HrRepository(this.persists);

  final bool persists;
  int reads = 0;
  Map<String, dynamic>? submitted;
  Map<String, dynamic> saved = {
    'hr_name': 'Previous HR',
    'hr_phone': '+91 98765 43210',
    'hr_email': 'old@example.com',
  };

  @override
  Future<CommonResponseModel<Map<String, dynamic>>> getHrProfile() async {
    reads++;
    return CommonResponseModel(
      success: true,
      message: '',
      data: {'hr_profile': saved},
    );
  }

  @override
  Future<CommonResponseModel<Map<String, dynamic>>> updateHrProfile(
    Map<String, dynamic> data,
  ) async {
    submitted = data;
    if (persists) saved = data;
    return const CommonResponseModel(success: true, message: '');
  }
}
