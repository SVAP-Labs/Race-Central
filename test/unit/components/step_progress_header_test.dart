// StepProgressHeader (IAME entry form step 2, 2026-11-28): label, clamping,
// progress value, wrapping on small phones, and its effect on the IAME
// entry-form page skeleton (banner 0.1h + header + PageView container 0.9h
// inside a non-Expanded SingleChildScrollView in a Column).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/step_progress_header.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_form_helpers.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  /// Collects non-GoogleFonts Flutter errors while [body] runs.
  Future<List<FlutterErrorDetails>> collectErrors(
      Future<void> Function() body) async {
    final errors = <FlutterErrorDetails>[];
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('GoogleFonts')) errors.add(d);
    };
    try {
      await body();
    } finally {
      FlutterError.onError = old;
    }
    return errors;
  }

  Widget host(Widget child, {double textScale = 1.0}) => MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: Column(children: [child])),
          ),
        ),
      );

  String headerText(WidgetTester tester) =>
      tester.widget<Text>(find.byType(Text).first).textSpan!.toPlainText();

  double progressValue(WidgetTester tester) => tester
      .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
      .value!;

  test('kIameFormSteps has one title per entry-form page (6)', () {
    expect(kIameFormSteps, hasLength(6));
    expect(kIameFormSteps.first, 'Driver & licence');
    expect(kIameFormSteps.last, 'Payment');
  });

  testWidgets('shows 1-based step, total and title; bar animates to share',
      (tester) async {
    await collectErrors(() async {
      await tester.pumpWidget(
          host(const StepProgressHeader(step: 1, titles: kIameFormSteps)));
      await tester.pumpAndSettle();
    });
    expect(headerText(tester), 'Step 2 of 6  ·  Racing number');
    expect(progressValue(tester), closeTo(2 / 6, 1e-9));

    await collectErrors(() async {
      await tester.pumpWidget(
          host(const StepProgressHeader(step: 5, titles: kIameFormSteps)));
      await tester.pumpAndSettle();
    });
    expect(headerText(tester), 'Step 6 of 6  ·  Payment');
    expect(progressValue(tester), closeTo(1.0, 1e-9));
  });

  testWidgets('out-of-range step is clamped (no RangeError)', (tester) async {
    await collectErrors(() async {
      await tester.pumpWidget(
          host(const StepProgressHeader(step: 9, titles: kIameFormSteps)));
      await tester.pumpAndSettle();
    });
    expect(tester.takeException(), isNull);
    expect(headerText(tester), 'Step 6 of 6  ·  Payment');

    await collectErrors(() async {
      await tester.pumpWidget(
          host(const StepProgressHeader(step: -1, titles: kIameFormSteps)));
      await tester.pumpAndSettle();
    });
    expect(headerText(tester), startsWith('Step 1 of 6'));
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('longest title fits at $width px with 1.3x text',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final errors = await collectErrors(() async {
        await tester.pumpWidget(host(
            const StepProgressHeader(step: 2, titles: kIameFormSteps),
            textScale: 1.3));
        await tester.pumpAndSettle();
      });
      expect(errors, isEmpty, reason: errors.join('\n'));
      expect(tester.takeException(), isNull);
    });
  }

  // HISTORICAL (frame before the 2026-11-29 bottom cut-off fix). The page no
  // longer looks like this: it is now SafeArea > Column > Expanded(Column[
  // banner 0.1h, Expanded(Padding(b40, Column[header, Expanded(PageView)]))])
  // and is pinned in test/unit/pages/iame_form_layout_test.dart. Kept only to
  // document why the header sits inside the form area. JK/MECO entry pages
  // may still use this old frame.
  // Old frame: Scaffold(appBar) > SafeArea >
  // Column > SingleChildScrollView (NOT Expanded, so it never scrolls) >
  // Column[banner 0.1h, ..., Container(0.9h, padding bottom 40, PageView)].
  // The 0.1h + 0.9h content is already taller than the body, so the bottom of
  // every PageView page sits in a strip below the screen that can't be
  // scrolled into view. Returns that strip's height in px.
  //   _Header.none    = before step 2
  //   _Header.above   = step 2 as written (header between banner and container)
  //   _Header.inside  = header inside the 0.9h container, Expanded PageView
  Future<double> hiddenBelowBody(WidgetTester tester,
      {required Size screen,
      required _Header header,
      EdgeInsets insets = EdgeInsets.zero}) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.view.padding =
        FakeViewPadding(top: insets.top, bottom: insets.bottom);
    tester.view.viewPadding =
        FakeViewPadding(top: insets.top, bottom: insets.bottom);
    final pageKey = GlobalKey();
    final bodyKey = GlobalKey();
    const stepHeader = StepProgressHeader(step: 0, titles: kIameFormSteps);
    await collectErrors(() async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) {
            final pageView = PageView(
              key: pageKey,
              children: const [SizedBox.expand()],
            );
            return Scaffold(
              appBar: AppBar(title: const Text('Event Entry Form')),
              body: SafeArea(
                key: bodyKey,
                child: Column(
                  children: [
                    SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                              height: MediaQuery.sizeOf(context).height * 0.1),
                          if (header == _Header.above) stepHeader,
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.9,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 40),
                              child: header == _Header.inside
                                  ? Column(children: [
                                      stepHeader,
                                      Expanded(child: pageView),
                                    ])
                                  : pageView,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ));
      await tester.pumpAndSettle();
    });
    tester.takeException(); // pre-existing RenderFlex overflow (debug only)
    final body = tester.getRect(find.byKey(bodyKey));
    final page = tester.getRect(find.byKey(pageKey));
    return page.bottom - (body.bottom - insets.bottom);
  }

  final screens = <String, (Size, EdgeInsets)>{
    'web 1280x900': (const Size(1280, 900), EdgeInsets.zero),
    'android 360x800 + gesture bar': (
      const Size(360, 800),
      const EdgeInsets.only(top: 24, bottom: 24)
    ),
    'iphone 390x844': (
      const Size(390, 844),
      const EdgeInsets.only(top: 47, bottom: 34)
    ),
  };

  for (final e in screens.entries) {
    testWidgets(
        'entry-form skeleton (${e.key}): header above the container '
        'pushes page bottoms further off-screen; inside it does not',
        (tester) async {
      addTearDown(tester.view.reset);
      Future<double> hidden(_Header h) => hiddenBelowBody(tester,
          screen: e.value.$1, header: h, insets: e.value.$2);
      final before = await hidden(_Header.none);
      final above = await hidden(_Header.above);
      final inside = await hidden(_Header.inside);
      // Documents the step-2 finding (QA 2026-11-28): + header height.
      expect(above, greaterThan(before + 40));
      // Recommended placement keeps the old geometry.
      expect(inside, closeTo(before, 0.01));
    });
  }
}

enum _Header { none, above, inside }
