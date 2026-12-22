import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/employer/widgets/common_button.dart';
import 'package:ohoenokri/employer/widgets/common_dialog.dart';
import 'package:ohoenokri/employer/widgets/common_text_field.dart';
import 'package:ohoenokri/employer/widgets/empty_state_widget.dart';
import 'package:ohoenokri/employer/widgets/employer_form_layout.dart';
import 'package:ohoenokri/employer/widgets/list_search_bar.dart';

void main() {
  testWidgets('form focus and save survive a short keyboard viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(640, 360);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.reset);
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            appBar: employerFormAppBar(
              context,
              'Company information',
              const BackButton(),
            ),
            body: EmployerFormWithSave(
              action: AppButton(
                label: 'Save company information',
                onPressed: () => saves++,
              ),
              child: const EmployerFormScroll(child: TextField()),
            ),
          ),
        ),
      ),
    );
    final input = find.byType(TextField);
    await tester.tap(input);
    final focus = tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode;
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    tester.view.padding = const FakeViewPadding(top: 24);
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save company information').hitTestable());
    expect(saves, 1);
  });

  for (final labels in [
    ('Save your employer profile changes', 'Keep editing', 'Confirm changes'),
    (
      'अपनी नियोक्ता प्रोफ़ाइल में बदलाव सहेजें',
      'संपादन जारी रखें',
      'बदलाव की पुष्टि करें',
    ),
  ]) {
    testWidgets('long actions fit at 320 dp and 200% text: ${labels.$1}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      bool? dialogResult;
      var presses = 0;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Padding(
                padding: const EdgeInsets.all(16),
                child: AppButton(
                  label: labels.$1,
                  prefixIcon: Icons.save_outlined,
                  onPressed: () async {
                    presses++;
                    dialogResult = await showDialog<bool>(
                      context: context,
                      builder: (_) => AppCommonDialog(
                        title: labels.$1,
                        message: labels.$1,
                        cancelLabel: labels.$2,
                        confirmLabel: labels.$3,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );

      final launchButton = find.byType(AppButton);
      expect(tester.getSize(launchButton).height, greaterThan(54));
      final caption = tester.widget<Text>(find.text(labels.$1));
      expect(caption.style!.fontSize, 16);
      expect(caption.maxLines, isNull);
      expect(find.byType(FittedBox), findsNothing);

      await tester.tap(launchButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(labels.$2));
      await tester.tap(find.text(labels.$2));
      await tester.pumpAndSettle();
      expect(dialogResult, isFalse);

      await tester.tap(launchButton);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(labels.$3));
      await tester.tap(find.text(labels.$3));
      await tester.pumpAndSettle();
      expect(dialogResult, isTrue);
      expect(presses, 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('field validation and search retain their callbacks', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    final search = TextEditingController();
    addTearDown(search.dispose);
    const error = 'Enter a valid phone number before continuing.';
    String? searchQuery;
    var clears = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 280,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Form(
                    key: formKey,
                    child: AppTextField(
                      label: 'Phone number',
                      validator: (value) => value == '1234' ? null : error,
                    ),
                  ),
                  ListSearchBar(
                    controller: search,
                    hint: 'Search jobs',
                    onChanged: (value) => searchQuery = value,
                    onClear: () {
                      search.clear();
                      clears++;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pumpAndSettle();
    expect(find.text(error), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '1234');
    expect(formKey.currentState!.validate(), isTrue);
    await tester.enterText(find.byType(TextField).last, 'accountant');
    await tester.pumpAndSettle();
    expect(searchQuery, 'accountant');
    await tester.tap(find.byKey(const ValueKey('clear')));
    await tester.pumpAndSettle();
    expect(clears, 1);
    expect(search.text, isEmpty);
    expect(find.text(error), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a short empty state can scroll to its action', (tester) async {
    const action = 'खोज के फ़िल्टर साफ़ करें';
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 180,
            child: EmptyStateWidget(
              title: 'कोई उम्मीदवार नहीं मिला',
              message: 'उम्मीदवारों को देखने के लिए खोज के फ़िल्टर बदलें।',
              buttonLabel: action,
              onButtonPressed: () => presses++,
            ),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text(action));
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    expect(presses, 1);
    expect(tester.takeException(), isNull);
  });
}
