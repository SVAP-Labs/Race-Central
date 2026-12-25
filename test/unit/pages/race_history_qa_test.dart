// HI1 (2026-12-13) race history: QA additions (no backend).
// Loader cache/refresh, query filters (own + approved + past), allowed
// navigation targets, Race Day entry points, IST edges, result edge cases.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/driver_race_history.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:race_central/pages/user_pages/race_history/past_event_page/past_event_page_widget.dart';
import 'package:race_central/pages/user_pages/race_history/race_history_widgets.dart';

const _home = 'lib/pages/user_pages/user_home_page/user_home_page_widget.dart';
const _history = 'lib/backend/supabase/driver_race_history.dart';
const _pastPage =
    'lib/pages/user_pages/race_history/past_event_page/past_event_page_widget.dart';
const _listPage =
    'lib/pages/user_pages/race_history/race_history_page/race_history_page_widget.dart';
const _widgets = 'lib/pages/user_pages/race_history/race_history_widgets.dart';

String _src(String p) => File(p).readAsStringSync().replaceAll('\r\n', '\n');

/// `XxxWidget.routeName` targets used in [src] (whitespace-insensitive).
Set<String> _routeTargets(String src) => RegExp(r'([A-Za-z0-9]+Widget)\s*\.routeName')
    .allMatches(src)
    .map((m) => m.group(1)!)
    .toSet();

EventRacesRow _race(String id, String type, {int? order, String? name}) =>
    EventRacesRow({
      'id': id,
      'event_id': 'e1',
      'category_id': 'c1',
      'race_name': name ?? type,
      'race_type': type,
      if (order != null) 'race_order': order,
    });

RaceResultsRow _result(String raceId, String? regId,
        {String? race, int? pos, num? pts, String? status}) =>
    RaceResultsRow({
      'race_id': raceId,
      if (regId != null) 'registration_id': regId,
      if (race != null) 'race': race,
      if (pos != null) 'finish_position': pos,
      if (pts != null) 'points': pts,
      if (status != null) 'status': status,
    });

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  void silenceFonts() {
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('GoogleFonts')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
  }

  group('RaceHistoryLoader', () {
    test('loads once per key; new key reloads', () async {
      final calls = <String>[];
      final l = RaceHistoryLoader<int>((k) async {
        calls.add(k);
        return calls.length;
      });
      final a = l.forKey('d1');
      expect(identical(a, l.forKey('d1')), isTrue);
      expect(await a, 1);
      expect(await l.forKey('d2'), 2);
      expect(calls, ['d1', 'd2']);
    });

    test('retry forgets the cached (failed) future', () async {
      var fail = true;
      final l = RaceHistoryLoader<int>((k) async {
        if (fail) throw Exception('offline');
        return 7;
      });
      await expectLater(l.forKey('d1'), throwsException);
      fail = false;
      // Still the cached failure until retry.
      await expectLater(l.forKey('d1'), throwsException);
      l.retry();
      expect(await l.forKey('d1'), 7);
    });

    test('refresh keeps the old value on failure and rethrows', () async {
      var n = 0;
      var fail = false;
      final l = RaceHistoryLoader<int>((k) async {
        if (fail) throw Exception('offline');
        return ++n;
      });
      expect(await l.forKey('d1'), 1);
      fail = true;
      await expectLater(l.refresh(), throwsException);
      expect(await l.forKey('d1'), 1);
      fail = false;
      await l.refresh();
      expect(await l.forKey('d1'), 2);
    });

    test('refresh before any key is a no-op', () async {
      var calls = 0;
      final l = RaceHistoryLoader<int>((k) async => ++calls);
      await l.refresh();
      expect(calls, 0);
    });
  });

  group('query filters (source pins)', () {
    final src = _src(_history);

    test('past entry is own + approved + by id, with a limit of 1', () {
      final i = src.indexOf('Future<RaceHistoryEntry?> loadPastRaceEntry');
      final body = src.substring(i, src.indexOf('Future<List<RaceHistoryEntry>> _historyFor'));
      expect(body, contains(".eq('id', registrationId)"));
      expect(body, contains(".eq('driver_id', driverId)"));
      expect(body, contains(".eq('status', 'approved')"));
      expect(body, contains('limit: 1'));
      // Blank ids never query (eq with '' would match nothing, but no call).
      expect(body, contains('driverId.trim().isEmpty || registrationId.trim().isEmpty'));
    });

    test('history list is own + approved; blank driver id -> no query', () {
      final i = src.indexOf('Future<List<RaceHistoryEntry>> loadDriverRaceHistory');
      final body = src.substring(i, src.indexOf('Future<RaceHistoryEntry?> loadPastRaceEntry'));
      expect(body, contains(".eq('driver_id', driverId).eq('status', 'approved')"));
      expect(body, contains('driverId.trim().isEmpty'));
      // No eqOrNull: a null/blank driver id must never mean "all drivers".
      expect(body.contains('eqOrNull'), isFalse);
    });

    test('past filter is applied after loading (date decides, IST)', () {
      final i = src.indexOf('Future<List<RaceHistoryEntry>> _historyFor');
      final body = src.substring(i);
      expect(body, contains('final today = istToday();'));
      expect(body, contains('pastDriverEntries(registrations, events, today)'));
      expect(body, contains(".inFilter('registration_id', regIds)"));
    });

    test('pastDriverEntries drops an approved entry whose event is not over',
        () {
      final regs = [
        EventRegistrationsRow({'id': 'r1', 'event_id': 'e1'}),
        EventRegistrationsRow({'id': 'r2', 'event_id': 'e2'}),
      ];
      final events = [
        EventsRow({'event_uid': 'e1', 'eventEndDate': '2026-12-13'}),
        EventsRow({'event_uid': 'e2', 'eventEndDate': '2026-12-12'}),
      ];
      final past = pastDriverEntries(regs, events, DateTime(2026, 12, 13));
      expect(past.map((e) => e.registration.id), ['r2']);
    });
  });

  group('IST edges', () {
    test('18:29:59Z is still the same IST day; 18:30Z is the next', () {
      expect(istToday(now: DateTime.utc(2026, 12, 12, 18, 29, 59)),
          DateTime(2026, 12, 12));
      expect(istToday(now: DateTime.utc(2026, 12, 12, 18, 30)),
          DateTime(2026, 12, 13));
    });

    test('month / year roll-over', () {
      expect(istToday(now: DateTime.utc(2026, 12, 31, 20)), DateTime(2027, 1, 1));
      expect(isPastEventEnd(DateTime(2026, 12, 31), DateTime(2027, 1, 1)), isTrue);
    });

    test('time part of the end date is ignored', () {
      expect(isPastEventEnd(DateTime(2026, 12, 12, 23, 59), DateTime(2026, 12, 13)),
          isTrue);
      expect(isPastEventEnd(DateTime(2026, 12, 13, 0, 1), DateTime(2026, 12, 13, 23)),
          isFalse);
    });
  });

  group('result edge cases', () {
    test('finished with position 0 -> status text, never P0', () {
      final r = historyRaceResult(
          _result('a', 'r1', race: 'Race 1', pos: 0, status: 'Finished'),
          _race('a', 'race_1'));
      expect(r.finished, isFalse);
      expect(r.text, 'R1 Finished');
      expect(r.text.contains('P0'), isFalse);
    });

    test('integer points from JSON (25) show as "25 pts"', () {
      final r = historyRaceResult(
          _result('a', 'r1', race: 'Finals', pos: 2, pts: 25, status: 'finished'),
          _race('a', 'finals'));
      expect(r.text, 'Final P2 · 25 pts');
    });

    test('DNS with a stored position still shows DNS', () {
      final r = historyRaceResult(
          _result('a', 'r1', race: 'Race 2', pos: 9, status: 'dns'),
          _race('a', 'race_2'));
      expect(r.text, 'R2 DNS');
    });

    test('race_type compared case-insensitively; singular "final" is ignored',
        () {
      final races = {
        'a': _race('a', 'FINALS', order: 1),
        'b': _race('b', 'final', order: 2),
        'c': _race('c', 'pre_finals', order: 0),
      };
      final out = historyRaceResults([
        _result('a', 'r1', race: 'Finals', pos: 1),
        _result('b', 'r1', race: 'Final', pos: 1),
        _result('c', 'r1', race: 'Pre Finals', pos: 1),
      ], races);
      expect(out.map((r) => r.text), ['Final P1']);
    });

    test('result rows of other registrations never reach a card', () {
      final out = buildRaceHistory(
        registrations: [
          EventRegistrationsRow({'id': 'r1', 'event_id': 'e1'}),
        ],
        events: [
          EventsRow({'event_uid': 'e1', 'eventEndDate': '2026-11-02'}),
        ],
        todayIst: DateTime(2026, 12, 13),
        races: [_race('a', 'race_1', order: 1)],
        results: [
          _result('a', 'r2', race: 'Race 1', pos: 1),
          _result('a', null, race: 'Race 1', pos: 2),
        ],
      );
      expect(out.single.results, isEmpty);
    });
  });

  group('historyDateRange', () {
    test("'-' when both missing; '-' for the missing side", () {
      expect(historyDateRange(null, null), '-');
      expect(historyDateRange(null, DateTime(2026, 12, 3)), '- - Dec 3, 2026');
      expect(historyDateRange(DateTime(2026, 12, 1), DateTime(2026, 12, 3)),
          'Dec 1, 2026 - Dec 3, 2026');
    });
  });

  group('navigation targets (read-only)', () {
    test('past event page only opens the six Race Day info pages', () {
      expect(_routeTargets(_src(_pastPage)), {
        'SchedulePageWidget',
        'OfEntryListPageWidget',
        'RaceResultsWidget',
        'TrackdetailsWidget',
        'NoticeBoardPageWidget',
        'RegulationsPageWidget',
      });
    });

    test('list page and shared widgets only open history pages', () {
      expect(_routeTargets(_src(_listPage)),
          {'PastEventPageWidget'});
      expect(_routeTargets(_src(_widgets)), {'RaceHistoryPageWidget'});
    });

    test('Schedule sets userChoosenEvent before pushing, like Race Day', () {
      final src = _src(_pastPage);
      final i = src.indexOf('void _openSchedule');
      final body = src.substring(i, src.indexOf('void _openEntryList'));
      expect(body.indexOf('FFAppState().userChoosenEvent = event.eventUid!'),
          lessThan(body.indexOf('SchedulePageWidget.routeName')));
    });

    test('Entry List passes the registration category', () {
      final src = _src(_pastPage);
      final i = src.indexOf('void _openEntryList');
      final body = src.substring(i, src.indexOf('void _openResults'));
      expect(body, contains("'category': serializeParam(\n          entry.registration.category,"));
    });
  });

  group('Race Day entry points', () {
    test('Race Day keeps its loader and only adds the two entry points', () {
      final src = _src(_home);
      expect(src, contains('actions: [NotificationsBell(), PastRacesLink()],'));
      expect(src, contains('SeePastRacesButton(),'));
      expect(src, contains('_model.entries.forDriver(valueOrDefault('));
      expect(src.contains('loadDriverRaceHistory'), isFalse);
    });

    Future<GoRouter> pumpRouter(WidgetTester tester, Widget home,
        {double width = 800, double textScale = 1.0}) async {
      silenceFonts();
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(appBar: AppBar(actions: [home])),
          ),
        ),
        GoRoute(
          name: 'raceHistoryPage',
          path: '/race-history',
          builder: (_, __) => const Scaffold(body: Text('HISTORY')),
        ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      return router;
    }

    testWidgets('wide: "Past races" label; tap pushes the history route',
        (tester) async {
      await pumpRouter(tester, const PastRacesLink());
      expect(tester.takeException(), isNull);
      expect(find.text(kPastRacesLinkText), findsOneWidget);
      await tester.tap(find.text(kPastRacesLinkText));
      await tester.pumpAndSettle();
      expect(find.text('HISTORY'), findsOneWidget);
    });

    testWidgets('narrow or large text: icon-only with tooltip, 48dp target',
        (tester) async {
      for (final (w, s) in [(360.0, 1.0), (800.0, 1.3)]) {
        await pumpRouter(tester, const PastRacesLink(), width: w, textScale: s);
        expect(find.text(kPastRacesLinkText), findsNothing, reason: '$w/$s');
        final btn = find.byType(IconButton);
        expect(btn, findsOneWidget);
        expect(tester.widget<IconButton>(btn).tooltip, kPastRacesLinkText);
        final size = tester.getSize(btn);
        expect(size.width, greaterThanOrEqualTo(48.0));
        expect(size.height, greaterThanOrEqualTo(48.0));
      }
    });

    testWidgets('"See your past races" pushes the history route',
        (tester) async {
      silenceFonts();
      final router = GoRouter(routes: [
        GoRoute(
          path: '/',
          builder: (_, __) =>
              const Scaffold(body: Center(child: SeePastRacesButton())),
        ),
        GoRoute(
          name: 'raceHistoryPage',
          path: '/race-history',
          builder: (_, __) => const Scaffold(body: Text('HISTORY')),
        ),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pump();
      await tester.tap(find.text(kSeePastRacesButtonText));
      await tester.pumpAndSettle();
      expect(find.text('HISTORY'), findsOneWidget);
    });
  });

  group('past event page without an id', () {
    for (final id in [null, '', '   ']) {
      testWidgets('registrationId ${id == null ? 'null' : "'$id'"} -> '
          'missing state, no query', (tester) async {
        silenceFonts();
        await tester.pumpWidget(
          MaterialApp(home: PastEventPageWidget(registrationId: id)),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.byType(EventInfoMissingState), findsOneWidget);
        expect(find.text(kPastEventTitle), findsOneWidget);
      });
    }
  });
}
