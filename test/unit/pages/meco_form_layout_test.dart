// MECO entry form frame (PG 10 M15/M17, 2026-12-05). Mirrors the page:
// AppBar + SafeArea > Column[banner 0.1h, Expanded(Padding(bottom 40,
// Column[StepProgressHeader, Expanded(PageView)]))]. Before, the PageView sat
// in a fixed 0.9h box inside a scroll view and the page bottoms were cut off.
// Each form page scrolls by itself; its last button must be reachable.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/step_progress_header.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_form_helpers.dart';

Widget frame({required double pageContentHeight, int step = 0}) => MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Event Entry Form')),
          body: SafeArea(
            top: true,
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.1,
                  child: const Placeholder(),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 40),
                    child: Column(
                      children: [
                        StepProgressHeader(step: step, titles: kMecoFormSteps),
                        Expanded(
                          child: PageView(
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              SingleChildScrollView(
                                key: const Key('page'),
                                child: Column(
                                  children: [
                                    SizedBox(height: pageContentHeight),
                                    ElevatedButton(
                                      key: const Key('next'),
                                      onPressed: () {},
                                      child: const Text('Save & Next'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const screens = {
    'web 1280x900': (Size(1280, 900), EdgeInsets.zero),
    'Android 360x800': (Size(360, 800), EdgeInsets.only(top: 24, bottom: 48)),
    'iPhone 390x844': (Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
  };

  for (final entry in screens.entries) {
    for (final contentHeight in [200.0, 590.0, 1500.0]) {
      testWidgets(
          '${entry.key}: last button reachable (content $contentHeight px)',
          (tester) async {
        final (size, padding) = entry.value;
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding =
            FakeViewPadding(top: padding.top, bottom: padding.bottom);
        tester.view.viewPadding =
            FakeViewPadding(top: padding.top, bottom: padding.bottom);
        addTearDown(tester.view.reset);
        final errors = <FlutterErrorDetails>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          if (!d.toString().contains('GoogleFonts')) errors.add(d);
        };
        addTearDown(() => FlutterError.onError = old);

        await tester.pumpWidget(frame(pageContentHeight: contentHeight));
        await tester.pump();
        await tester.drag(
            find.byKey(const Key('page')), const Offset(0, -3000));
        await tester.pumpAndSettle();
        FlutterError.onError = old;

        expect(errors.map((e) => e.exceptionAsString()).toList(), isEmpty,
            reason: 'no overflow');
        final button = tester.getRect(find.byKey(const Key('next')));
        expect(button.bottom, lessThanOrEqualTo(size.height - padding.bottom),
            reason: 'button fully on screen above the safe area');
      });
    }
  }

  // qa-reviewer 2026-12-05: smallest phones and an open keyboard (Scaffold
  // resizes the body; the banner still uses 0.1 of the FULL height).
  const tight = {
    'small phone 320x568': (Size(320, 568), 0.0),
    'Android 360x640 + keyboard 280': (Size(360, 640), 280.0),
    'iPhone SE 375x667 + keyboard 260': (Size(375, 667), 260.0),
  };
  for (final entry in tight.entries) {
    testWidgets('${entry.key}: no overflow, last button above the keyboard',
        (tester) async {
      final (size, keyboard) = entry.value;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
      final errors = <FlutterErrorDetails>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.toString().contains('GoogleFonts')) errors.add(d);
      };
      addTearDown(() => FlutterError.onError = old);

      await tester.pumpWidget(frame(pageContentHeight: 900, step: 2));
      await tester.pump();
      await tester.drag(find.byKey(const Key('page')), const Offset(0, -3000));
      await tester.pumpAndSettle();
      FlutterError.onError = old;

      expect(errors.map((e) => e.exceptionAsString()).toList(), isEmpty,
          reason: 'no overflow');
      final button = tester.getRect(find.byKey(const Key('next')));
      expect(button.bottom, lessThanOrEqualTo(size.height - keyboard));
      expect(tester.getSize(find.byKey(const Key('page'))).height,
          greaterThan(40),
          reason: 'some room left for the form page');
    });
  }

  testWidgets('step header shows "Step 6 of 6" with the last title',
      (tester) async {
    await tester.pumpWidget(frame(pageContentHeight: 100, step: 5));
    await tester.pump();
    expect(find.textContaining('Step 6 of 6'), findsOneWidget);
    expect(find.textContaining(kMecoFormSteps.last), findsOneWidget);
  });
}
