// HI1 (2026-12-13) race history: pure rules (no backend).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/driver_race_history.dart';
import 'package:race_central/backend/supabase/supabase.dart';

EventRegistrationsRow _reg(String id, String eventId,
        {String? category, int? entryNumber, String? teamName}) =>
    EventRegistrationsRow({
      'id': id,
      'event_id': eventId,
      'driver_id': 'd1',
      'status': 'approved',
      if (category != null) 'category': category,
      if (entryNumber != null) 'entry_number': entryNumber,
      if (teamName != null) 'teamName': teamName,
    });

EventsRow _event(String uid, String? end,
        {String? name, String? champ}) =>
    EventsRow({
      'event_uid': uid,
      'event_name': name ?? uid,
      if (end != null) 'eventEndDate': end,
      if (champ != null) 'event_championship': champ,
    });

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
        {String? race, int? pos, double? pts, String? status}) =>
    RaceResultsRow({
      'race_id': raceId,
      if (regId != null) 'registration_id': regId,
      if (race != null) 'race': race,
      if (pos != null) 'finish_position': pos,
      if (pts != null) 'points': pts,
      if (status != null) 'status': status,
    });

void main() {
  group('istToday', () {
    test('UTC evening is already the next day in IST', () {
      expect(istToday(now: DateTime.utc(2026, 12, 13, 18, 31)),
          DateTime(2026, 12, 14));
      expect(istToday(now: DateTime.utc(2026, 12, 13, 18, 29)),
          DateTime(2026, 12, 13));
    });

    test('is date-only', () {
      final t = istToday(now: DateTime.utc(2026, 1, 1, 10, 45, 12));
      expect([t.hour, t.minute, t.second], [0, 0, 0]);
    });
  });

  group('isPastEventEnd (strict, IST date)', () {
    final today = DateTime(2026, 12, 13);

    test('event ending today is still current', () {
      expect(isPastEventEnd(DateTime(2026, 12, 13), today), isFalse);
      // A time of day on the end date does not matter.
      expect(isPastEventEnd(DateTime(2026, 12, 13, 23, 59), today), isFalse);
    });

    test('event that ended yesterday is past', () {
      expect(isPastEventEnd(DateTime(2026, 12, 12), today), isTrue);
    });

    test('future and null end dates are not past', () {
      expect(isPastEventEnd(DateTime(2026, 12, 14), today), isFalse);
      expect(isPastEventEnd(null, today), isFalse);
    });

    test('date column string parses to its own calendar day', () {
      final e = _event('e', '2026-12-12');
      expect(isPastEventEnd(e.eventEndDate, today), isTrue);
      expect(isPastEventEnd(_event('e', '2026-12-13').eventEndDate, today),
          isFalse);
    });
  });

  group('entry text', () {
    test('entry number 0 / null -> "-"', () {
      expect(historyEntryNumberText(0), '-');
      expect(historyEntryNumberText(null), '-');
      expect(historyEntryNumberText(27), '27');
    });

    test('team only when non-empty', () {
      expect(historyTeamName(null), isNull);
      expect(historyTeamName('  '), isNull);
      expect(historyTeamName(' Team A '), 'Team A');
    });
  });

  group('result summary', () {
    test('race label shortening', () {
      expect(shortRaceLabel('Race 1'), 'R1');
      expect(shortRaceLabel('race_3'), 'R3');
      expect(shortRaceLabel('Finals'), 'Final');
      expect(shortRaceLabel('FINAL'), 'Final');
      expect(shortRaceLabel('Grand Final'), 'Grand Final');
      expect(shortRaceLabel(null, raceType: 'race_2'), 'R2');
      expect(shortRaceLabel('', raceType: 'finals'), 'Final');
      expect(shortRaceLabel(null), '-');
    });

    test('karting finals: one chip with position and points', () {
      final races = {'f': _race('f', 'finals', order: 5)};
      final r = historyRaceResults(
          [_result('f', 'r1', race: 'Finals', pos: 3, pts: 12, status: 'finished')],
          races);
      expect(r.map((x) => x.text), ['Final P3 · 12 pts']);
      expect(r.single.finished, isTrue);
    });

    test('JK races ordered by race_order; DNS/DNF/DQ/DSQ mixed case', () {
      final races = {
        'a': _race('a', 'race_1', order: 1),
        'b': _race('b', 'race_2', order: 2),
        'c': _race('c', 'race_3', order: 3),
      };
      final r = historyRaceResults([
        _result('c', 'r1', race: 'Race 3', pos: 5, pts: 10, status: 'Finished'),
        _result('a', 'r1', race: 'Race 1', pos: 3, pts: 15, status: 'FINISHED'),
        _result('b', 'r1', race: 'Race 2', pos: 9, pts: 2, status: 'dnf'),
      ], races);
      expect(r.map((x) => x.text), ['R1 P3 · 15 pts', 'R2 DNF', 'R3 P5 · 10 pts']);

      String one(String status) => historyRaceResults(
              [_result('a', 'r1', race: 'Race 1', pos: 4, pts: 8, status: status)],
              races)
          .single
          .text;
      expect(one('DNS'), 'R1 DNS');
      expect(one('Dnf'), 'R1 DNF');
      expect(one('dq'), 'R1 DSQ');
      expect(one('DSQ'), 'R1 DSQ');
    });

    test('null position never shows P0/null; points not shown', () {
      final races = {'a': _race('a', 'race_1', order: 1)};
      final finishedNoPos = historyRaceResults(
          [_result('a', 'r1', race: 'Race 1', pts: 5, status: 'finished')], races);
      expect(finishedNoPos.single.text, 'R1 Finished');
      final zero = historyRaceResults(
          [_result('a', 'r1', race: 'Race 1', pos: 0, status: 'finished')], races);
      expect(zero.single.text, 'R1 Finished');
      final nothing = historyRaceResults(
          [_result('a', 'r1', race: 'Race 1')], races);
      expect(nothing.single.text, 'R1 -');
      for (final t in [finishedNoPos, zero, nothing].map((l) => l.single.text)) {
        expect(t.contains('P0'), isFalse);
        expect(t.contains('null'), isFalse);
        expect(t.contains('pts'), isFalse);
      }
    });

    test('finished without points shows the position only', () {
      final races = {'a': _race('a', 'finals')};
      expect(
          historyRaceResults(
                  [_result('a', 'r1', race: 'Final', pos: 1, status: 'finished')],
                  races)
              .single
              .text,
          'Final P1');
      expect(formatPoints(12.5), '12.5');
      expect(formatPoints(0), '0');
    });

    test('practice, qualifying, pre_finals, heats are ignored', () {
      final races = {
        'p': _race('p', 'practice', order: 1),
        'q': _race('q', 'qualifying', order: 2),
        'h': _race('h', 'heats', order: 3),
        'pf': _race('pf', 'pre_finals', order: 4),
        'w': _race('w', 'warm_up', order: 5),
        'f': _race('f', 'Finals', order: 6),
      };
      final r = historyRaceResults([
        for (final id in ['p', 'q', 'h', 'pf', 'w', 'f'])
          _result(id, 'r1', race: id == 'f' ? 'Finals' : id, pos: 2, pts: 1, status: 'finished'),
      ], races);
      expect(r.map((x) => x.label), ['Final']);
    });

    test('no race rows / unknown race -> empty (not published)', () {
      expect(historyRaceResults([], {}), isEmpty);
      expect(
          historyRaceResults(
              [_result('missing', 'r1', pos: 1, status: 'finished')], {}),
          isEmpty);
      expect(kResultsNotPublishedText, 'Results not published');
    });
  });

  group('buildRaceHistory + seasons', () {
    final today = DateTime(2026, 12, 13);

    test('keeps only past events; missing event / null end date excluded', () {
      final list = buildRaceHistory(
        registrations: [
          _reg('r1', 'past'),
          _reg('r2', 'today'),
          _reg('r3', 'noEnd'),
          _reg('r4', 'missing'),
          _reg('r5', 'future'),
        ],
        events: [
          _event('past', '2026-12-12'),
          _event('today', '2026-12-13'),
          _event('noEnd', null),
          _event('future', '2027-01-05'),
        ],
        todayIst: today,
      );
      expect(list.map((e) => e.registration.id), ['r1']);
    });

    test('one card per registration, results linked by registration id only',
        () {
      final list = buildRaceHistory(
        registrations: [
          _reg('r1', 'e1', category: 'Senior'),
          _reg('r2', 'e1', category: 'Junior'),
        ],
        events: [_event('e1', '2026-11-01')],
        todayIst: today,
        races: [_race('f', 'finals')],
        results: [
          _result('f', 'r2', race: 'Finals', pos: 2, pts: 18, status: 'finished'),
          _result('f', null, race: 'Finals', pos: 1, pts: 25, status: 'finished'),
        ],
      );
      expect(list.map((e) => e.registration.id), ['r2', 'r1']);
      expect(list[0].results.single.text, 'Final P2 · 18 pts');
      expect(list[1].results, isEmpty);
    });

    test('newest first, grouped by chship_year, fallback end-date year', () {
      final champs = [
        RaceChampionshipRow({'chship_id': 'c25', 'chship_year': '2025'}),
        RaceChampionshipRow({'chship_id': 'c26', 'chship_year': '2026'}),
      ];
      final list = buildRaceHistory(
        registrations: [
          _reg('a', 'e1'),
          _reg('b', 'e2'),
          _reg('c', 'e3'),
          _reg('d', 'e4'),
        ],
        events: [
          _event('e1', '2026-03-01', champ: 'c26'),
          _event('e2', '2026-11-20', champ: 'c26'),
          // Season 2025 championship finishing in Jan 2026.
          _event('e3', '2026-01-10', champ: 'c25'),
          // No championship -> year of the end date.
          _event('e4', '2024-06-01'),
        ],
        championships: champs,
        todayIst: today,
      );
      expect(list.map((e) => e.registration.id), ['b', 'a', 'c', 'd']);
      final seasons = groupRaceHistoryBySeason(list);
      expect(seasons.map((s) => s.season), ['2026', '2025', '2024']);
      expect(seasons[0].entries.map((e) => e.registration.id), ['b', 'a']);
      expect(seasons[1].entries.single.registration.id, 'c');
    });
  });

  test('Race Day loader is unchanged: still filters isEventCompleted', () {
    final src =
        File('lib/backend/supabase/driver_entries.dart').readAsStringSync();
    expect(src.contains(".eqOrNull('isEventCompleted', false)"), isTrue);
    final history =
        File('lib/backend/supabase/driver_race_history.dart').readAsStringSync();
    expect(history.contains('isEventCompleted\','), isFalse);
    expect(history.contains('.insert('), isFalse);
    expect(history.contains('.update('), isFalse);
    expect(history.contains('.delete('), isFalse);
  });

  test('past event pages never open a registration form or live pages', () {
    for (final p in [
      'lib/pages/user_pages/race_history/race_history_page/race_history_page_widget.dart',
      'lib/pages/user_pages/race_history/past_event_page/past_event_page_widget.dart',
      'lib/pages/user_pages/race_history/race_history_widgets.dart',
    ]) {
      final src = File(p).readAsStringSync();
      for (final s in [
        'MecoRegistrationWidget',
        'IameRegistrationWidget',
        'JKRegistrationWidget',
        'IameEventRegistration',
        'EventRegistrationComponent',
        'ScrutinycheckWidget',
        'ScrutinyWidget',
        'ScrutinyFormWidget',
        'LiveTimingViewWidget',
        'StreamingPageWidget',
        'showDriverTyresSheet',
      ]) {
        expect(src.contains(s), isFalse, reason: '$s in $p');
      }
    }
  });
}
