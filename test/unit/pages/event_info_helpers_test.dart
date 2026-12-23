// PG (11) event info pages, round 1 (2026-12-06): pure rules + placeholder
// defaults of the event info pages (schedule, regulations, notice board,
// entry list, results, track info, live timing, streaming).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/flutter_flow/flutter_flow_youtube_player.dart';
import 'package:race_central/pages/user_pages/function_pages/entry_list/entry_card/entry_card_widget.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/function_pages/results/result_row/result_row_widget.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/pages/user_pages/function_pages/session_tile/session_tile_widget.dart';

EventRegistrationsRow reg(String driver, {int? number, String? status}) =>
    EventRegistrationsRow({
      'driver_id': driver,
      'event_id': 'e1',
      if (number != null) 'entry_number': number,
      if (status != null) 'status': status,
    });

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('E1 ids', () {
    test('null / blank ids are not usable as filters', () {
      expect(hasEventInfoId(null), isFalse);
      expect(hasEventInfoId(''), isFalse);
      expect(hasEventInfoId('   '), isFalse);
      expect(hasEventInfoId('abc'), isTrue);
    });

    test('valueOrDash', () {
      expect(valueOrDash(null), '-');
      expect(valueOrDash(''), '-');
      expect(valueOrDash('  '), '-');
      expect(valueOrDash('Team A'), 'Team A');
    });

    test('usable links exclude blank and NA', () {
      expect(isUsableLink(null), isFalse);
      expect(isUsableLink(''), isFalse);
      expect(isUsableLink(' NA '), isFalse);
      expect(isUsableLink('na'), isFalse);
      expect(isUsableLink('https://youtube.com/@x'), isTrue);
    });
  });

  group('E3 results message', () {
    test('race without result rows says yet to be published', () {
      expect(kResultsNoneMessage, 'Results are yet to be published.');
    });
  });

  group('E2 results search', () {
    test('no category -> pick category; no race -> pick race', () {
      expect(resultsSearchBlockMessage(), kResultsPickCategoryMessage);
      expect(resultsSearchBlockMessage(categoryId: '', raceName: 'Race 1'),
          kResultsPickCategoryMessage);
      expect(
          resultsSearchBlockMessage(categoryId: 'c1'), kResultsPickRaceMessage);
      expect(resultsSearchBlockMessage(categoryId: 'c1', raceName: ' '),
          kResultsPickRaceMessage);
      expect(resultsSearchBlockMessage(categoryId: 'c1', raceName: 'Race 1'),
          isNull);
    });
  });

  group('E15 entry list', () {
    test('approved only, sorted by number, no number last', () {
      final rows = [
        reg('d1', number: 12, status: 'approved'),
        reg('d2', status: 'approved'),
        reg('d3', number: 3, status: 'approved'),
        reg('d4', number: 1, status: 'pending_submission'),
        reg('d5', number: 2, status: 'rejected'),
        reg('d6', number: 100, status: 'approved'),
        reg('d7', status: 'approved'),
        reg('d8', number: 3),
      ];
      final out = entryListRows(rows).map((r) => r.driverId).toList();
      expect(out, ['d3', 'd1', 'd6', 'd2', 'd7']);
    });

    test('numeric sort (not text): 9 before 10', () {
      final out = entryListRows([
        reg('a', number: 10, status: 'approved'),
        reg('b', number: 9, status: 'approved'),
      ]).map((r) => r.driverId);
      expect(out, ['b', 'a']);
    });

    test('driver ids for one app_users query: unique', () {
      expect(entryDriverIds([reg('d1'), reg('d2'), reg('d1')]), ['d1', 'd2']);
      expect(entryDriverIds([]), isEmpty);
    });
  });

  group('E9 youtube ids', () {
    test('watch / embed / youtu.be / live, http and https', () {
      const id = 'abcDEF12345';
      expect(youtubeVideoIdFromUrl('https://www.youtube.com/watch?v=$id'), id);
      expect(youtubeVideoIdFromUrl('http://youtube.com/watch?v=$id&t=1'), id);
      expect(youtubeVideoIdFromUrl('https://www.youtube.com/embed/$id'), id);
      expect(youtubeVideoIdFromUrl('https://youtu.be/$id?si=x'), id);
      expect(youtubeVideoIdFromUrl('http://youtu.be/$id'), id);
      expect(youtubeVideoIdFromUrl('https://www.youtube.com/live/$id'), id);
      expect(
          youtubeVideoIdFromUrl('https://youtube.com/live/$id?feature=share'),
          id);
      expect(youtubeVideoIdFromUrl(id), id);
    });

    test('unknown / NA / blank -> null', () {
      expect(youtubeVideoIdFromUrl('NA'), isNull);
      expect(youtubeVideoIdFromUrl(''), isNull);
      expect(youtubeVideoIdFromUrl('   '), isNull);
      expect(youtubeVideoIdFromUrl('https://example.org/video'), isNull);
    });
  });

  group('E4 / E8 component defaults', () {
    Future<void> pump(WidgetTester tester, Widget child) async {
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.toString().contains('GoogleFonts')) old?.call(d);
      };
      addTearDown(() => FlutterError.onError = old);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SizedBox(width: 400, child: child)),
      ));
      await tester.pump();
    }

    testWidgets('entry card: no team, name, number -> "-" (no crash)',
        (tester) async {
      await pump(tester, const EntryCardWidget());
      expect(tester.takeException(), isNull);
      expect(find.text('-'), findsNWidgets(3));
      expect(find.text('Lewis Hamilton'), findsNothing);
      expect(find.text('44'), findsNothing);
    });

    testWidgets('entry card shows the given values', (tester) async {
      await pump(
          tester,
          const EntryCardWidget(
              compNumber: '7', name: 'Driver', teamName: 'Team'));
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Driver'), findsOneWidget);
      expect(find.text('Team'), findsOneWidget);
    });

    testWidgets('result row defaults', (tester) async {
      await pump(tester, const ResultRowWidget());
      expect(find.text('Max Verstappen'), findsNothing);
      expect(find.text('NA'), findsNothing);
      expect(find.text('-'), findsNWidgets(3));
    });

    testWidgets('session tile defaults', (tester) async {
      await pump(tester, const SessionTileWidget(icon: Icon(Icons.menu_book)));
      expect(find.text('Free Practice 1'), findsNothing);
      expect(find.text('LIVE'), findsNothing);
      expect(find.text('Remaining: 14:02'), findsNothing);
      expect(find.text('-'), findsNWidgets(3));
    });

    testWidgets('track stat defaults', (tester) async {
      await pump(
          tester,
          AppStatTile(
              icon: Icons.link,
              label: valueOrDash(null),
              value: valueOrDash('  ')));
      expect(find.text('7.004 km'), findsNothing);
      expect(find.text('-'), findsNWidgets(2));
    });
  });

  group('source checks', () {
    const forbidden = [
      'Max Verstappen',
      'Lewis Hamilton',
      'Red Bull Racing',
      'Formula 1',
      '7.004 km',
      'Free Practice 1',
      'Remaining: 14:02',
      'Starts in 2h 15m',
      "'LIVE'",
      "'44'",
      'unsplash.com',
    ];

    List<File> dartFiles(String dir) => Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    test('E8: no placeholder names / values in lib/', () {
      for (final f in dartFiles('lib')) {
        final src = f.readAsStringSync();
        for (final s in forbidden) {
          expect(src.contains(s), isFalse, reason: '$s in ${f.path}');
        }
      }
    });

    test('E1: event info pages never filter by a widget id via eqOrNull', () {
      final files = [
        ...dartFiles('lib/pages/user_pages/function_pages'),
        ...dartFiles('lib/pages/user_pages/event_details'),
      ];
      final re = RegExp(r"eqOrNull\(\s*'[^']+',\s*widget\.");
      var sawEntryList = false;
      for (final f in files) {
        final src = f.readAsStringSync();
        // The entry list's dead `if (false)` category dropdown (E19, the
        // only eqOrNull(widget.eventID) left) was removed in the AppPage
        // restyle (2026-12-23), so every file is now checked in full; no
        // exemption may come back.
        if (f.path.contains('of_entry_list_page_widget.dart')) {
          sawEntryList = true;
          expect(src.contains('if (false)'), isFalse, reason: f.path);
        }
        expect(re.hasMatch(src), isFalse, reason: f.path);
      }
      expect(sawEntryList, isTrue);
    });

    test('E13/TA1: Allocated Tyres opens the tyre sheet, not Live Streaming',
        () {
      final src =
          File('lib/pages/user_pages/user_home_page/user_home_page_widget.dart')
              .readAsStringSync();
      final i = src.indexOf("'Allocated Tyres'");
      expect(i, greaterThan(0));
      final handler = src.substring(src.lastIndexOf('onPressed:', i), i);
      expect(handler.contains('StreamingPageWidget'), isFalse);
      // TA1 (2026-12-06): opens the driver's own assigned tyre lots.
      expect(handler.contains('showDriverTyresSheet'), isTrue);
    });
  });
}
