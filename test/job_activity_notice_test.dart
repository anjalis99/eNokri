import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/core/session/account_type.dart';
import 'package:ohoenokri/shared/job_activity_notice.dart';
import 'package:ohoenokri/shared/job_activity_popup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final translations = <String, Map<String, String>>{};
  setUpAll(() async {
    for (final language in ['en', 'hi']) {
      final copy = jsonDecode(
        await rootBundle.loadString('assets/localization/$language.json'),
      ) as Map<String, dynamic>;
      translations[language] = copy.cast<String, String>();
    }
  });

  tearDown(() {
    Get.reset();
    Get.clearTranslations();
  });

  test('push event metadata is interpreted for its recipient role', () {
    const shortlist = {'type': 'application_shortlisted'};
    const hired = {'event': 'job_request_hired'};
    const rejected = {
      'type': 'application_status_updated',
      'application_status': ' REJECTED ',
    };
    const applied = {'notification_type': 'application_received'};
    const reply = {'action_type': 'candidate_replied'};

    const user = AccountType.user;
    const provider = AccountType.employer;
    expect(JobActivityNotice.fromPayload(shortlist, user), JobActivityNotice.shortlisted);
    expect(JobActivityNotice.fromPayload(hired, user), JobActivityNotice.hired);
    expect(JobActivityNotice.fromPayload(rejected, user), JobActivityNotice.rejected);
    expect(JobActivityNotice.fromPayload(applied, provider), JobActivityNotice.applied);
    expect(JobActivityNotice.fromPayload(reply, provider), JobActivityNotice.replied);
    expect(JobActivityNotice.fromPayload(shortlist, provider), isNull);
    expect(JobActivityNotice.fromPayload(applied, user), isNull);
    expect(JobActivityNotice.fromPayload({'type': 'job_posted'}, user), isNull);
  });

  for (final locale in ['en', 'hi']) {
    for (final notice in JobActivityNotice.values) {
      testWidgets('${notice.name} popup uses ${locale.toUpperCase()} copy', (
        tester,
      ) async {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        var presented = false;
        var opened = false;
        const jobTitle = 'Sales associate';
        await tester.pumpWidget(
          GetMaterialApp(
            locale: Locale(locale),
            translationsKeys: translations,
            home: Scaffold(
              body: JobActivityPopup(
                notice: notice,
                jobTitle: jobTitle,
                onShown: () {
                  if (presented) return false;
                  return presented = true;
                },
                onOpen: () => opened = true,
                child: const SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final copy = translations[locale]!;
        final title = copy['job_notice_${notice.name}_title']!;
        final message = copy['job_notice_${notice.name}_message']!;
        expect(find.text(title), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(find.text(jobTitle), findsOneWidget);
        expect(find.text(copy['ok']!), findsOneWidget);

        await tester.tap(find.text(copy['job_notice_view_details']!));
        await tester.pumpAndSettle();
        expect(opened, isTrue);
        expect(find.text(title), findsNothing);
      });
    }
  }
}
