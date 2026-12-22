import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/themes/app_themes.dart';
import 'package:ohoenokri/employer/localization/translation_keys.dart';
import 'package:ohoenokri/employer/modules/candidates/application_detail_controller.dart';
import 'package:ohoenokri/employer/modules/candidates/screens/application_detail_screen.dart';
import 'package:ohoenokri/employer/theme/app_colors.dart';
import 'package:ohoenokri/shared/app_screen_background.dart';

void main() {
  testWidgets('saved candidate details can open again without an application', (
    tester,
  ) async {
    addTearDown(Get.reset);

    Future<void> openCandidate() async {
      await tester.tap(find.text('Open saved candidate'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Saved candidate'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Material && widget.color == appScreenBackground,
        ),
        findsWidgets,
      );
      expect(find.text('Resume.pdf'), findsOneWidget);
      final bookmark = find.byIcon(Icons.bookmark_rounded);
      final back = find.byIcon(Icons.arrow_back_ios_new_rounded);
      for (final icon in [bookmark, back]) {
        expect(icon, findsOneWidget);
        final color =
            tester.widget<Icon>(icon).color ??
            IconTheme.of(tester.element(icon)).color;
        expect(
          color,
          icon == bookmark
              ? AppColors.secondary
              : Theme.of(tester.element(icon)).colorScheme.onSurface,
        );
      }
      expect(find.text(TKeys.shortlist), findsNothing);
      expect(find.text(TKeys.hire), findsNothing);
      expect(find.text(TKeys.reject), findsNothing);
    }

    await tester.pumpWidget(
      ScreenUtilInit(
        builder: (_, _) => GetMaterialApp(
          theme: AppThemes.buildLightTheme(
            const Color(0xFF2555A0),
            Colors.white,
          ),
          home: Scaffold(
            body: TextButton(
              onPressed: () => Get.toNamed(
                '/candidate',
                arguments: {
                  'fromSaved': true,
                  'preview': {
                    'id': 21,
                    'full_name': 'Saved candidate',
                    'resume': {'file_name': 'Resume.pdf'},
                  },
                },
              ),
              child: const Text('Open saved candidate'),
            ),
          ),
          getPages: [
            GetPage(
              name: '/candidate',
              page: () => const ApplicationDetailScreen(),
            ),
          ],
        ),
      ),
    );

    await openCandidate();
    Get.back<void>();
    await tester.pumpAndSettle();
    await openCandidate();

    final ctrl = Get.find<ApplicationDetailController>();
    ctrl.jobId = '12';
    ctrl.applicationId = '24';
    ctrl.appData.value = {...ctrl.appData.value!, 'status': 'applied'};
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(TKeys.shortlist), findsOneWidget);
    expect(find.text(TKeys.reject), findsOneWidget);
  });
}
