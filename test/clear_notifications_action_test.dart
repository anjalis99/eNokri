import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/shared/clear_notifications_action.dart';

void main() {
  for (final role in ['user', 'employer']) {
    testWidgets('$role cancel, confirmation, and duplicate tap protection', (tester) async {
      final clearing = false.obs;
      final completion = Completer<bool>();
      var calls = 0;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          appBar: AppBar(actions: [
            ClearNotificationsAction(
              clearing: clearing,
              sessionKey: () => '$role:fixture',
              onClear: () async {
                calls++;
                clearing.value = true;
                final result = await completion.future;
                clearing.value = false;
                return result;
              },
            ),
          ]),
        ),
      ));

      final action = find.byTooltip('notifications_clear_action');
      final confirm = find.widgetWithText(TextButton, 'notifications_clear_action');
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'cancel'));
      await tester.pumpAndSettle();
      expect(calls, 0);

      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pump(const Duration(milliseconds: 500));
      expect(calls, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(action, findsNothing);

      completion.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('notifications_clear_success'), findsOneWidget);
    });
  }
}
