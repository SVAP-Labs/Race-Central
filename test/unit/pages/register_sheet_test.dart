// Register sheets (IAME, JK, MECO) in the new look, 2026-12-22: the shared
// frame, and which fields and lists each sheet passes to it. No backend.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/register_sheet.dart';
import 'package:race_central/flutter_flow/form_field_controller.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('GoogleFonts') ||
          details.exceptionAsString().contains('google_fonts')) {
        return;
      }
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
  });

  for (final size in const [Size(320, 640), Size(844, 390), Size(1400, 900)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('choose, error, Register, Cancel: $size ${scale}x',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        final controller = FormFieldController<String>(null);
        String? chosen;
        var registers = 0;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: RegisterSheet(
                      formKey: GlobalKey<FormState>(),
                      error: 'Please choose your entry category.',
                      onRegister: () async => registers++,
                      fields: [
                        RegisterSheetField(
                          label: 'Entry Category',
                          child: RegisterSheetDropdown(
                            controller: controller,
                            options: const ['Senior', 'Junior'],
                            hint: 'Select Category...',
                            onChanged: (value) => chosen = value,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Please choose your entry category.'), findsOneWidget);

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        await tap(find.text('Select Category...'));
        await tester.tap(find.text('Junior').last);
        await tester.pumpAndSettle();
        expect(chosen, 'Junior');
        await tap(find.text('Register'));
        expect(registers, 1);
        await tap(find.text('Cancel'));
        expect(find.byType(RegisterSheet), findsNothing);
      });
    }
  }

  test('each championship keeps its own fields and lists', () {
    const d = 'lib/pages/user_pages/';
    String read(String path) => File('$d$path').readAsStringSync();
    final iame = read(
        'iame_pages/iame_event_registration/iame_event_registration_widget.dart');
    final jk = read(
        'jk_pages/j_k_registration_component/j_k_registration_component_widget.dart');
    final meco = read(
        'meco_pages/event_registration_component/event_registration_component_widget.dart');
    for (final s in [iame, jk, meco]) {
      expect(s, contains("label: 'Entry Category'"));
      expect(s, contains('onRegister: _register'));
    }
    expect(iame, contains('.iameKartingTeams'));
    expect(meco, contains('.kartingTeams'));
    expect(jk, isNot(contains("label: 'Team Name'")));
  });
}
