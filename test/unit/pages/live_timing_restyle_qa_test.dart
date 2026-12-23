// QA pins for the AppPage restyle of Live Timing (2026-12-23). Same query,
// guard and web view args as before (CLAUDE.md rule 2; pins marked HEAD were
// checked against `git show HEAD:` before the restyle). Pumped cases use a
// null / blank id (no query, no backend) or AppPage.fill with a plain child
// (no platform view in tests).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/function_pages/livetiming/live_timing_view/live_timing_view_widget.dart';

const _page = 'lib/pages/user_pages/function_pages/livetiming/'
    'live_timing_view/live_timing_view_widget.dart';

String _src() => File(_page).readAsStringSync();

/// Source without `//` comments and whitespace.
String _flat() => _src()
    .replaceAll(RegExp(r'(?<![:/])//[^\n]*'), '')
    .replaceAll(RegExp(r'\s+'), '');

void _ignoreFontErrors() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final s = details.exceptionAsString();
    if (s.contains('GoogleFonts') || s.contains('google_fonts')) return;
    previous?.call(details);
  };
  addTearDown(() => FlutterError.onError = previous);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('Live Timing source pins', () {
    test('query + id guard + retry unchanged (HEAD)', () {
      final flat = _flat();
      for (final p in [
        "EventsTable().queryRows(queryFn:(q)=>q.eq('event_uid',"
            "widget.eventID!,),limit:1,)",
        'if(hasEventInfoId(widget.eventID)){_eventFuture=_loadEvent();}',
        'if(_eventFuture==null){',
        'onRetry:()=>safeSetState(()=>_eventFuture=_loadEvent())',
        "event?.eventLiveTimingLink?.trim()??''",
        'title:kLiveTimingMissingTitle,message:kLiveTimingMissingMessage',
        'icon:Icons.timer_off_rounded',
      ]) {
        expect(flat, contains(p), reason: p);
      }
      expect(RegExp(r'Table\(\)').allMatches(_src()).length, 1);
      expect(flat, isNot(contains('eqOrNull')));
    });

    test('web view args unchanged and sized from its constraints (HEAD)', () {
      expect(
        _flat(),
        contains('LayoutBuilder(builder:(context,constraints)=>'
            'FlutterFlowWebView(content:liveTimingLink,'
            'width:constraints.maxWidth,height:constraints.maxHeight,'
            'verticalScroll:true,horizontalScroll:false,),)'),
      );
    });

    test('fill template, no clip around the platform view, theme tokens only',
        () {
      final flat = _flat();
      expect(flat, contains('returnAppPage.fill('));
      expect(flat, isNot(contains('ClipRRect')));
      expect(flat, isNot(contains('ClipRect')));
      expect(flat, isNot(contains('Opacity')));
      expect(_src(), isNot(contains('Color(0x')));
      expect(_src(), isNot(contains('Colors.')));
    });
  });

  group('Live Timing pumped (no backend)', () {
    for (final id in <String?>[null, '', '   ']) {
      testWidgets('id ${id == null ? 'null' : "'$id'"} -> missing state',
          (tester) async {
        _ignoreFontErrors();
        await tester.pumpWidget(
            MaterialApp(home: LiveTimingViewWidget(eventID: id)));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(AppPage), findsOneWidget);
        expect(find.byType(EventInfoMissingState), findsOneWidget);
        expect(find.text('Live Timing'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('AppPage.fill layout', () {
    Future<void> pumpFill(WidgetTester tester,
        {required Size size,
        double textScale = 1.0,
        EdgeInsets viewInsets = EdgeInsets.zero,
        EdgeInsets padding = EdgeInsets.zero}) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              viewInsets: viewInsets,
              padding: padding,
              viewPadding: padding,
            ),
            child: AppPage.fill(
              title: 'Live Timing with a rather long championship title',
              subtitle: 'Round 7 - a long subtitle line that wraps',
              child: LayoutBuilder(
                builder: (context, c) {
                  // A web view needs finite width/height.
                  expect(c.maxWidth.isFinite, isTrue);
                  expect(c.maxHeight.isFinite, isTrue);
                  return const SizedBox.expand(key: Key('fill'));
                },
              ),
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    testWidgets('small phone, 2x text: no overflow, child stays visible',
        (tester) async {
      _ignoreFontErrors();
      await pumpFill(tester, size: const Size(320, 568), textScale: 2.0);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byKey(const Key('fill'))).height,
          greaterThan(0));
    });

    testWidgets('keyboard open: body shrinks, no overflow', (tester) async {
      _ignoreFontErrors();
      await pumpFill(tester,
          size: const Size(390, 800),
          viewInsets: const EdgeInsets.only(bottom: 300));
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byKey(const Key('fill'))).bottom,
          lessThanOrEqualTo(800 - 300));
    });

    testWidgets('bottom inset (home indicator) is kept clear', (tester) async {
      _ignoreFontErrors();
      await pumpFill(tester,
          size: const Size(390, 844),
          padding: const EdgeInsets.only(top: 47, bottom: 34));
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byKey(const Key('fill'))).bottom,
          closeTo(844 - 34 - 12, 0.5));
    });

    testWidgets('landscape phone: header fits, child gets the rest',
        (tester) async {
      _ignoreFontErrors();
      await pumpFill(tester, size: const Size(800, 360));
      expect(tester.takeException(), isNull);
      final header = tester.getRect(find.byType(AppPageHeader));
      final child = tester.getRect(find.byKey(const Key('fill')));
      expect(child.top, greaterThanOrEqualTo(header.bottom));
      expect(child.height, greaterThan(100));
    });
  });
}
