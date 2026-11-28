// IAME entry form: bottom cut-off fix (2026-11-29). Mirrors the page frame:
// AppBar + SafeArea > Column > Expanded(Column[banner 0.1h,
// Expanded(Padding(bottom 40, Column[StepProgressHeader, Expanded(PageView)]))]).
// Each form page scrolls by itself; its last button must be reachable.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/step_progress_header.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_form_helpers.dart';

Widget frame({required double pageContentHeight, bool withField = false}) =>
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Event Entry Form')),
          body: SafeArea(
            top: true,
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.1,
                        child: const Placeholder(),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                              0, 0, 0, 40),
                          child: Column(
                            children: [
                              const StepProgressHeader(
                                  step: 1, titles: kIameFormSteps),
                              Expanded(
                                child: PageView(
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  children: [
                                    SingleChildScrollView(
                                      key: const Key('page'),
                                      child: Column(
                                        children: [
                                          SizedBox(height: pageContentHeight),
                                          if (withField)
                                            const TextField(
                                                key: Key('field')),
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
        tester.view.padding = FakeViewPadding(
            top: padding.top, bottom: padding.bottom);
        tester.view.viewPadding = FakeViewPadding(
            top: padding.top, bottom: padding.bottom);
        addTearDown(tester.view.reset);
        final errors = <FlutterErrorDetails>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          if (!d.toString().contains('GoogleFonts')) errors.add(d);
        };
        addTearDown(() => FlutterError.onError = old);

        await tester.pumpWidget(frame(pageContentHeight: contentHeight));
        await tester.pump();
        await tester.drag(find.byKey(const Key('page')), const Offset(0, -3000));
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

  // Keyboard open (Scaffold.resizeToAvoidBottomInset default true): the body
  // shrinks; the fixed part (banner 0.1h of the FULL screen + header + 40)
  // stays, the PageView takes the rest and the focused field is scrolled
  // above the keyboard. (QA 2026-11-29)
  Future<List<String>> pumpWithKeyboard(WidgetTester tester,
      {required Size size,
      required double top,
      required double keyboard,
      double contentHeight = 1500}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(top: top);
    tester.view.viewPadding = FakeViewPadding(top: top);
    addTearDown(tester.view.reset);
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('GoogleFonts')) {
        errors.add(d.exceptionAsString());
      }
    };
    try {
      await tester
          .pumpWidget(frame(pageContentHeight: contentHeight, withField: true));
      await tester.showKeyboard(find.byKey(const Key('field')));
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = old;
    }
    return errors;
  }

  const keyboards = {
    'Android 360x800 portrait, kbd 330': (Size(360, 800), 24.0, 330.0),
    'iPhone 390x844 portrait, kbd 346': (Size(390, 844), 47.0, 346.0),
    'iPhone SE 375x667 portrait, kbd 300': (Size(375, 667), 20.0, 300.0),
  };
  for (final e in keyboards.entries) {
    testWidgets('${e.key}: focused field visible above keyboard, no overflow',
        (tester) async {
      final (size, top, kbd) = e.value;
      final errors =
          await pumpWithKeyboard(tester, size: size, top: top, keyboard: kbd);
      expect(errors, isEmpty);
      final field = tester.getRect(find.byKey(const Key('field')));
      expect(field.bottom, lessThanOrEqualTo(size.height - kbd));
      expect(field.top, greaterThanOrEqualTo(top));
    });
  }

  // Known limit (not a regression: the old frame overflowed at every size):
  // phone landscape + keyboard leaves less body height than the fixed part.
  testWidgets('Android landscape 800x360 + kbd 180: fixed part overflows',
      (tester) async {
    final errors = await pumpWithKeyboard(tester,
        size: const Size(800, 360), top: 24, keyboard: 180);
    expect(errors.any((e) => e.contains('overflowed')), isTrue);
  });

  // Web: browser window resized at runtime keeps the frame consistent.
  testWidgets('web resize 1280x900 -> 1000x500 -> 400x700: no overflow',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final errors = <String>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('GoogleFonts')) {
        errors.add(d.exceptionAsString());
      }
    };
    try {
      for (final s in const [Size(1280, 900), Size(1000, 500), Size(400, 700)]) {
        tester.view.physicalSize = s;
        await tester.pumpWidget(frame(pageContentHeight: 1500));
        await tester.pumpAndSettle();
        await tester.drag(
            find.byKey(const Key('page')), const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byKey(const Key('next'))).bottom,
            lessThanOrEqualTo(s.height));
      }
    } finally {
      FlutterError.onError = old;
    }
    expect(errors, isEmpty);
  });
}
