// JK entry form frame + step header (QA 2026-11-29). Mirrors the page frame of
// j_k_registration_widget.dart: AppBar + SafeArea > Column[banner 0.1h,
// Expanded(Padding(bottom 40, Column[StepProgressHeader, Expanded(PageView)]))],
// each PageView page scrolls by itself. The real page can't be pumped (it
// queries Supabase in initState) until the S2 repository seam exists.
// Also pins the header during animateToPage(4) from page 2 (team page skipped):
// onPageChanged reports page 3 on the way, which must never show "Entrant team".

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/step_progress_header.dart';
import 'package:race_central/pages/user_pages/jk_pages/jk_form_helpers.dart';

/// Same structure as the JK page; [pageContentHeight] fakes a page's form.
class JkFrame extends StatefulWidget {
  const JkFrame({
    super.key,
    required this.pageContentHeight,
    this.skipTeam = false,
    this.withField = false,
    this.controller,
  });

  final double pageContentHeight;
  final bool skipTeam;
  final bool withField;
  final PageController? controller;

  @override
  State<JkFrame> createState() => JkFrameState();
}

class JkFrameState extends State<JkFrame> {
  int currentPage = 0;
  final pagesSeen = <int>[];

  Widget page(int i) => SingleChildScrollView(
        key: Key('page$i'),
        primary: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: widget.pageContentHeight),
            if (widget.withField && i == 0) const TextField(key: Key('field')),
            ElevatedButton(
              key: Key('next$i'),
              onPressed: () {},
              child: const Text('Save & Next'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Event Entry Form')),
        body: SafeArea(
          top: true,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              SizedBox(
                width: MediaQuery.sizeOf(context).width,
                height: MediaQuery.sizeOf(context).height * 0.1,
                child: const Placeholder(),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 0, 40),
                  child: Column(
                    children: [
                      StepProgressHeader(
                        step:
                            jkStepIndex(currentPage, skipTeam: widget.skipTeam),
                        titles: jkStepTitles(
                            skipTeam: widget.skipTeam, numberByLot: false),
                      ),
                      Expanded(
                        child: PageView(
                          onPageChanged: (i) => setState(() {
                            currentPage = i;
                            pagesSeen.add(i);
                          }),
                          physics: const NeverScrollableScrollPhysics(),
                          controller: widget.controller,
                          children: [for (var i = 0; i < 5; i++) page(i)],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Collects non-GoogleFonts framework errors while [body] runs.
Future<List<String>> collectErrors(Future<void> Function() body) async {
  final errors = <String>[];
  final old = FlutterError.onError;
  FlutterError.onError = (d) {
    if (!d.toString().contains('GoogleFonts')) {
      errors.add(d.exceptionAsString());
    }
  };
  try {
    await body();
  } finally {
    FlutterError.onError = old;
  }
  return errors;
}

String headerText(WidgetTester tester) => tester
    .widget<Text>(find.descendant(
        of: find.byType(StepProgressHeader), matching: find.byType(Text)))
    .textSpan!
    .toPlainText();

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const screens = {
    'web 1280x900': (Size(1280, 900), EdgeInsets.zero),
    'Android 360x800': (Size(360, 800), EdgeInsets.only(top: 24, bottom: 48)),
    'iPhone 390x844': (Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
    'iPhone SE 375x667': (Size(375, 667), EdgeInsets.only(top: 20)),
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

        final errors = await collectErrors(() async {
          await tester.pumpWidget(
              MaterialApp(home: JkFrame(pageContentHeight: contentHeight)));
          await tester.pump();
          await tester.drag(
              find.byKey(const Key('page0')), const Offset(0, -3000));
          await tester.pumpAndSettle();
        });

        expect(errors, isEmpty, reason: 'no overflow');
        final button = tester.getRect(find.byKey(const Key('next0')));
        expect(button.bottom, lessThanOrEqualTo(size.height - padding.bottom),
            reason: 'button fully on screen above the safe area');
        // The header sits above the page, not over it.
        final header = tester.getRect(find.byType(StepProgressHeader));
        final pageRect = tester.getRect(find.byType(PageView));
        expect(header.bottom, lessThanOrEqualTo(pageRect.top));
      });
    }
  }

  const keyboards = {
    'Android 360x800 portrait, kbd 330': (Size(360, 800), 24.0, 330.0),
    'iPhone SE 375x667 portrait, kbd 300': (Size(375, 667), 20.0, 300.0),
  };
  for (final e in keyboards.entries) {
    testWidgets('${e.key}: focused field visible above keyboard, no overflow',
        (tester) async {
      final (size, top, kbd) = e.value;
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = FakeViewPadding(top: top);
      tester.view.viewPadding = FakeViewPadding(top: top);
      addTearDown(tester.view.reset);

      final errors = await collectErrors(() async {
        await tester.pumpWidget(MaterialApp(
            home: JkFrame(pageContentHeight: 1500, withField: true)));
        await tester.showKeyboard(find.byKey(const Key('field')));
        tester.view.viewInsets = FakeViewPadding(bottom: kbd);
        await tester.pumpAndSettle();
      });

      expect(errors, isEmpty);
      final field = tester.getRect(find.byKey(const Key('field')));
      expect(field.bottom, lessThanOrEqualTo(size.height - kbd));
      expect(field.top, greaterThanOrEqualTo(top));
    });
  }

  testWidgets('web resize 1280x900 -> 1000x500 -> 400x700: no overflow',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final errors = await collectErrors(() async {
      for (final s in const [Size(1280, 900), Size(1000, 500), Size(400, 700)]) {
        tester.view.physicalSize = s;
        await tester.pumpWidget(
            const MaterialApp(home: JkFrame(pageContentHeight: 1500)));
        await tester.pumpAndSettle();
        await tester.drag(
            find.byKey(const Key('page0')), const Offset(0, -3000));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byKey(const Key('next0'))).bottom,
            lessThanOrEqualTo(s.height));
      }
    });
    expect(errors, isEmpty);
  });

  group('header while animating between pages', () {
    Future<(JkFrameState, PageController, List<String>)> pumpAt(
        WidgetTester tester,
        {required bool skipTeam,
        required int startPage}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = PageController(initialPage: 0);
      addTearDown(controller.dispose);
      await collectErrors(() async {
        await tester.pumpWidget(MaterialApp(
            home: JkFrame(
                pageContentHeight: 200,
                skipTeam: skipTeam,
                controller: controller)));
        controller.jumpToPage(startPage);
        await tester.pumpAndSettle();
      });
      final state = tester.state<JkFrameState>(find.byType(JkFrame));
      state.pagesSeen.clear();
      return (state, controller, <String>[]);
    }

    Future<void> animateAndRecord(WidgetTester tester, PageController c,
        int target, List<String> texts) async {
      await collectErrors(() async {
        final done = c.animateToPage(target,
            duration: const Duration(milliseconds: 300), curve: Curves.ease);
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 10));
          texts.add(headerText(tester));
        }
        await done;
        await tester.pumpAndSettle();
        texts.add(headerText(tester));
      });
    }

    testWidgets('no-team: Next 2 -> 4 never shows "Entrant team"',
        (tester) async {
      final (state, c, texts) =
          await pumpAt(tester, skipTeam: true, startPage: 2);
      expect(headerText(tester), 'Step 3 of 4  ·  Address & emergency');
      await animateAndRecord(tester, c, 4, texts);

      expect(state.pagesSeen, contains(3),
          reason: 'onPageChanged reports the passed-through page');
      expect(texts.where((t) => t.contains('Entrant team')), isEmpty);
      expect(texts.toSet(), {
        'Step 3 of 4  ·  Address & emergency',
        'Step 4 of 4  ·  Documents & submit',
      });
      expect(texts.last, 'Step 4 of 4  ·  Documents & submit');
      expect(state.currentPage, 4);
    });

    testWidgets('no-team: Back 4 -> 2 never shows "Entrant team"',
        (tester) async {
      final (state, c, texts) =
          await pumpAt(tester, skipTeam: true, startPage: 4);
      await animateAndRecord(tester, c, 2, texts);
      expect(texts.where((t) => t.contains('Entrant team')), isEmpty);
      expect(texts.last, 'Step 3 of 4  ·  Address & emergency');
      expect(state.currentPage, 2);
    });

    testWidgets('team category: 2 -> 3 -> 4 shows steps 3, 4, 5 of 5',
        (tester) async {
      final (state, c, texts) =
          await pumpAt(tester, skipTeam: false, startPage: 2);
      expect(headerText(tester), 'Step 3 of 5  ·  Address & emergency');
      await animateAndRecord(tester, c, 3, texts);
      expect(texts.last, 'Step 4 of 5  ·  Entrant team');
      await animateAndRecord(tester, c, 4, texts);
      expect(texts.last, 'Step 5 of 5  ·  Documents & submit');
      expect(state.currentPage, 4);
    });
  });
}
