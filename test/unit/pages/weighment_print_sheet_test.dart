// SH2 / WS1 + WS2 (2026-11-29): weighment print bottom sheet.
//
// No Supabase / Firebase: `RaceSelector` loads in initState inside a
// try/catch, and `Supabase.instance` (not initialised in tests) throws there,
// so the selector just shows its error state. Print with no race ticked
// returns before `generateWeighmentSheet` is called.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/custom_code/actions/index.dart' as actions;
import 'package:race_central/pages/scruitneer_pages/weighment_print_sheet/weighment_print_helpers.dart';
import 'package:race_central/pages/scruitneer_pages/weighment_print_sheet/weighment_print_sheet_widget.dart';

const _pageText = 'Page under the sheet';

/// Opens the sheet like the scrutineer landing page does (transparent,
/// scroll-controlled modal sheet, 0.7 x screen height).
Future<void> _openSheet(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showModalBottomSheet(
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                enableDrag: false,
                useSafeArea: true,
                context: context,
                builder: (context) => Padding(
                  padding: MediaQuery.viewInsetsOf(context),
                  child: SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.7,
                    child: const WeighmentPrintSheetWidget(eventID: 'e1'),
                  ),
                ),
              ),
              child: const Text(_pageText),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text(_pageText));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  void ignoreFontErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('GoogleFonts') || msg.contains('google_fonts')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  test('generateWeighmentSheet signature: Future<bool> (compiles, WS2)', () {
    // lib/custom_code is excluded from `flutter analyze`; this pins that the
    // action compiles with the new return type used by the sheet.
    const Future<bool> Function(String, String?, List<String>?) fn =
        actions.generateWeighmentSheet;
    expect(fn, isNotNull);
  });

  testWidgets('sheet fills its 0.7h slot without overflow', (tester) async {
    ignoreFontErrors();
    phoneSize(tester);
    await _openSheet(tester);

    expect(find.byType(WeighmentPrintSheetWidget), findsOneWidget);
    expect(tester.getSize(find.byType(WeighmentPrintSheetWidget)).height,
        closeTo(915 * 0.7, 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancel closes the sheet (WS1)', (tester) async {
    ignoreFontErrors();
    phoneSize(tester);
    await _openSheet(tester);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(WeighmentPrintSheetWidget), findsNothing);
    expect(find.text(_pageText), findsOneWidget);
  });

  testWidgets('Print with no race ticked: message shown INSIDE the sheet (WS2)',
      (tester) async {
    ignoreFontErrors();
    phoneSize(tester);
    await _openSheet(tester);

    await tester.tap(find.text('Print'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));

    final message = find.text(kWeighmentSelectRaceMessage);
    expect(message, findsOneWidget);
    // The snack bar must belong to the sheet's own Scaffold; on the page
    // Scaffold it is drawn under the modal sheet and can't be seen.
    expect(
      find.descendant(
        of: find.byType(WeighmentPrintSheetWidget),
        matching: message,
      ),
      findsOneWidget,
      reason: 'message is on the page under the sheet, not in the sheet',
    );
  });
}
