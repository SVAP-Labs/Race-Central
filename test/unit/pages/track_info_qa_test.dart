// QA pins for the Track Info redesign on AppPage (2026-12-22).
// Same data and behaviour as before: one RaceTracksTable query filtered by id,
// guarded by hasEventInfoId, Retry rebuilds the future, every field still
// shown with '-' for empty values. No backend is called: the pumped cases use
// a null / blank id, which never builds a query.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/function_pages/results/track_info/trackdetails/trackdetails_widget.dart';

const _path =
    'lib/pages/user_pages/function_pages/results/track_info/trackdetails/trackdetails_widget.dart';

String _src() => File(_path).readAsStringSync();

/// Source without whitespace, so formatting changes don't break the pins.
String _flat() => _src().replaceAll(RegExp(r'\s+'), '');

void main() {
  group('Track Info source pins', () {
    test('one query: RaceTracksTable filtered by eq(id, trackID), limit 1', () {
      final flat = _flat();
      expect(
        flat,
        contains("RaceTracksTable().queryRows(queryFn:(q)=>q.eq('id',"
            'widget.trackID!,),limit:1,)'),
      );
      expect(RegExp(r'Table\(\)').allMatches(_src()).length, 1,
          reason: 'nothing new fetched');
      expect(flat, isNot(contains('eqOrNull')));
    });

    test('query only when hasEventInfoId(trackID); retry rebuilds the future',
        () {
      final flat = _flat();
      expect(
          flat,
          contains(
              'if(hasEventInfoId(widget.trackID)){_trackFuture=_loadTrack();}'));
      expect(flat,
          contains('onRetry:()=>safeSetState(()=>_trackFuture=_loadTrack())'));
      expect(flat, contains('if(_trackFuture==null){return_missing();}'));
    });

    test('every field shown before is still shown, empty -> dash', () {
      final flat = _flat();
      for (final f in [
        'valueOrDash(track.trackName)',
        'valueOrDash(track.trackLocation)',
        'valueOrDash(track.trackLength)',
        'valueOrDash(track.poleDirection)',
        "track.trackCorners?.toString()??kMissingValue",
        'track.trackImage',
      ]) {
        expect(flat, contains(f), reason: f);
      }
      for (final label in ["'TotalLength'", "'StartPole'", "'Corners'"]) {
        expect(flat, contains(label), reason: label);
      }
    });

    test(
        'image card always shown: photo, or "No track image" (user 2026-12-22)',
        () {
      final flat = _flat();
      expect(flat, contains('image.isEmpty?const_NoTrackImage()'));
      expect(flat, contains('errorBuilder:(_,__,___)=>const_NoTrackImage()'));
      expect(_src(), contains("'No track image'"));
      // The photo stays a separate card, never the header banner.
      expect(flat, isNot(contains('bannerUrl:')));
    });

    test('route name/path unchanged', () {
      expect(TrackdetailsWidget.routeName, 'trackdetails');
      expect(TrackdetailsWidget.routePath, '/trackdetails');
    });

    test('no hard-coded Color(0x..) and no dart:io / dart:html', () {
      final src = _src();
      expect(src, isNot(contains('Color(0x')));
      expect(src, isNot(contains("dart:io")));
      expect(src, isNot(contains("dart:html")));
    });
  });

  group('Track Info without an id (no backend)', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(() {
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        final s = details.exceptionAsString();
        if (s.contains('GoogleFonts') || s.contains('google_fonts')) return;
        previous?.call(details);
      };
      addTearDown(() => FlutterError.onError = previous);
    });

    for (final id in <String?>[null, '', '   ']) {
      testWidgets(
          'id ${id == null ? 'null' : "'$id'"}: styled missing card, '
          'header + back on 320 dp', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester
            .pumpWidget(MaterialApp(home: TrackdetailsWidget(trackID: id)));
        await tester.pump(const Duration(seconds: 1));

        expect(tester.takeException(), isNull);
        expect(find.text('Track Info'), findsOneWidget);
        expect(find.text(kTrackMissingTitle), findsOneWidget);
        expect(find.byType(AppBackButton), findsOneWidget);
        expect(
            tester.getSize(find.byType(AppBackButton)), const Size(48.0, 48.0));
        expect(find.bySemanticsLabel('Back'), findsOneWidget);
      });
    }
  });

  testWidgets('AppStatGrid: 320 dp phone, long values wrap without overflow',
      (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final s = details.exceptionAsString();
      if (s.contains('GoogleFonts') || s.contains('google_fonts')) return;
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: AppPage(title: 'Track Info', children: [
        AppInfoCard(
          icon: Icons.track_changes,
          title: 'A Very Long Racing Circuit Name With Configuration',
          detail: 'Some Long Town Name, Some Long Region Name',
          detailIcon: Icons.location_on_rounded,
        ),
        AppStatGrid(tiles: [
          AppStatTile(
              icon: Icons.straighten_rounded,
              label: 'Total Length',
              value: '5.125 km'),
          AppStatTile(
              icon: Icons.sort_outlined,
              label: 'Start Pole',
              value: 'Counter-clockwise'),
          AppStatTile(
              icon: Icons.rounded_corner, label: 'Corners', value: '16'),
        ]),
      ]),
    ));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('Counter-clockwise'), findsOneWidget);
  });
}
