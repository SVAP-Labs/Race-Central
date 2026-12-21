// 2026-12-03: an event published with empty optional fields (JK Racing
// Festival R2 had no banner) must not crash the driver's Register / Event
// details buttons or the entry forms. Pure rules + source checks, no backend.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/pages/user_pages/event_registration_guard.dart';

void main() {
  const d = 'lib/pages/user_pages/';

  test('event needs id and championship to open', () {
    EventsRow row(Map<String, dynamic> d) => EventsRow(d);
    expect(
        eventReadyForRegistration(
            row({'event_uid': 'e1', 'event_championship': 'c1'})),
        isTrue);
    expect(
        eventReadyForRegistration(row({'event_championship': 'c1'})), isFalse);
    expect(eventReadyForRegistration(row({'event_uid': 'e1'})), isFalse);
    expect(
        eventReadyForRegistration(
            row({'event_uid': ' ', 'event_championship': 'c1'})),
        isFalse);
    // Banner, colours, late-fee date, QR are optional.
    expect(
        eventReadyForRegistration(row({
          'event_uid': 'e1',
          'event_championship': 'c1',
          'eventBanner': null,
          'evenLateFeeDate': null,
          'event_pColour': null,
          'PaymentQR': null,
        })),
        isTrue);
  });

  test('late fee applies from the late-fee date; none = normal fee', () {
    final d = DateTime(2026, 12, 10);
    expect(lateFeeApplies(d, DateTime(2026, 12, 9)), isFalse);
    expect(lateFeeApplies(d, d), isTrue);
    expect(lateFeeApplies(d, DateTime(2026, 12, 11)), isTrue);
    expect(lateFeeApplies(null, DateTime(2030)), isFalse);
  });

  test('MECO fee: empty or missing = 0, a set fee unchanged', () {
    expect(mecoFeeOrZero(null), '0');
    expect(mecoFeeOrZero(''), '0');
    expect(mecoFeeOrZero('  '), '0');
    expect(mecoFeeOrZero('17700'), '17700');
    expect(mecoFeeOrZero('17,700'), '17,700');
  });

  test('late period: late fee, or the entry fee when there is none', () {
    expect(lateOrEntryFee('26,550', '17,700'), '26,550');
    expect(lateOrEntryFee(null, '17,700'), '17,700');
    expect(lateOrEntryFee('', '17,700'), '17,700');
    expect(lateOrEntryFee(' ', '17,700'), '17,700');
    // Neither set: MECO shows 0.
    expect(mecoFeeOrZero(lateOrEntryFee(null, null)), '0');
  });

  test('MECO late radio and IAME fee line use the fallback', () {
    final meco =
        File('${d}meco_pages/meco_registration/meco_registration_widget.dart')
            .readAsStringSync();
    expect(
        RegExp(r'mecoFeeOrZero\(lateOrEntryFee\(rowEventCategoriesRow\?\.lateEntryFee,\s*rowEventCategoriesRow\?\.entryFee\)\)')
            .hasMatch(meco),
        isTrue);
    final iame =
        File('${d}iame_pages/iame_registration/iame_registration_widget.dart')
            .readAsStringSync();
    expect("'Entry Fee - ₹ \${iameEntryFee(".allMatches(iame), hasLength(2));
  });

  test('event list passes event fields without forcing them', () {
    // Moved to event_actions.dart (2026-12-21), shared by Home and Events.
    final s = File('${d}event_actions.dart').readAsStringSync();
    expect(
        RegExp(r'event\s*\.(eventUid|eventChampionship|'
                r'eventBanner|evenLateFeeDate|eventPColour|eventPText|'
                r'paymentQR)!')
            .hasMatch(s),
        isFalse);
    // Event details + Register both check the event first.
    expect('if (!_checkEventReady(context, event))'.allMatches(s),
        hasLength(2));
    expect('eventReadyForRegistration(event)'.allMatches(s), hasLength(1));
  });

  test('entry forms survive missing banner, colours and late-fee date', () {
    for (final f in [
      'iame_pages/iame_registration/iame_registration_widget.dart',
      'meco_pages/meco_registration/meco_registration_widget.dart',
      'jk_pages/j_k_registration/j_k_registration_widget.dart',
    ]) {
      final s = File('$d$f').readAsStringSync();
      expect(
          RegExp(r'widget\s*\.(eventpColour|eventpText|lateFeeDate)!')
              .hasMatch(s),
          isFalse,
          reason: f);
      expect(s, contains("(_model.psBannerImage ?? '').isEmpty"), reason: f);
    }
  });

  test('MECO fee step reads category fees through mecoFeeOrZero', () {
    final s =
        File('${d}meco_pages/meco_registration/meco_registration_widget.dart')
            .readAsStringSync();
    expect(
        // (radioButtonEventCategoriesRow is inside `if (false)`: never runs.)
        RegExp(r'(rowEventCategoriesRow|containerEventCategoriesRow)!?\s*'
                r'\.(entryFee|lateEntryFee|tyreFee|fuelFee)!')
            .hasMatch(s),
        isFalse);
    for (final f in ['entryFee', 'tyreFee']) {
      expect(s, contains('mecoFeeOrZero('), reason: f);
      expect(s, contains('?.$f)'), reason: f);
    }
  });

  group('registrationOpen (end date inclusive until 23:59 IST, 2026-12-19)', () {
    // End date as read from the DATE column: local midnight of that day.
    final end = DateTime(2026, 12, 20);
    // IST instants expressed in UTC (IST = UTC+5:30).
    DateTime ist(int d, int h, int m) =>
        DateTime.utc(2026, 12, d, h, m).subtract(const Duration(hours: 5, minutes: 30));

    test('open before and on the whole last day', () {
      expect(registrationOpen(end, now: ist(19, 12, 0)), isTrue);
      expect(registrationOpen(end, now: ist(20, 0, 0)), isTrue);
      expect(registrationOpen(end, now: ist(20, 23, 59)), isTrue);
    });

    test('closed from 00:00 IST the next day', () {
      expect(registrationOpen(end, now: ist(21, 0, 0)), isFalse);
      expect(registrationOpen(end, now: ist(25, 10, 0)), isFalse);
    });

    test('no end date = closed (unchanged)', () {
      expect(registrationOpen(null, now: ist(1, 0, 0)), isFalse);
    });

    test('opens at 00:00 IST on the opening date (user 2026-12-22)', () {
      EventsRow event(String? start, String? end) =>
          EventsRow({'eventRegStartDate': start, 'eventRegEndDate': end});
      final e = event('2026-12-19', '2026-12-20');
      expect(eventRegistrationOpen(e, now: ist(18, 23, 59)), isFalse);
      expect(eventRegistrationOpen(e, now: ist(19, 0, 0)), isTrue);
      expect(eventRegistrationOpen(e, now: ist(20, 23, 59)), isTrue);
      expect(eventRegistrationOpen(e, now: ist(21, 0, 0)), isFalse);
      // No opening date: open until the end date, as before.
      expect(eventRegistrationOpen(event(null, '2026-12-20'),
          now: ist(1, 0, 0)), isTrue);
      expect(eventRegistrationOpen(event('2026-12-19', null),
          now: ist(19, 0, 0)), isFalse);
    });

    test('events list uses the rule for Register and the closed chip', () {
      final s = File('${d}user_events_list_page/event_cards.dart')
          .readAsStringSync();
      expect('eventRegistrationOpen(event)'.allMatches(s).length, 2);
      expect(s, contains('kRegistrationClosedLabel'));
      expect(s, isNot(contains('eventRegEndDate! >=')));
    });

    // QA 2026-12-19: device timezone must not matter. The DATE column string
    // parses to local midnight of the right day on any device; only y/m/d is
    // used, and "today" is IST from the UTC instant.
    test('QA: end date read via the row parser keeps its calendar day', () {
      final row = EventsRow({'eventRegEndDate': '2026-12-20'});
      final parsed = row.eventRegEndDate!;
      expect([parsed.year, parsed.month, parsed.day], [2026, 12, 20]);
      expect(registrationOpen(parsed, now: ist(20, 23, 59)), isTrue);
      expect(registrationOpen(parsed, now: ist(21, 0, 0)), isFalse);
    });

    test('QA: time part / UTC flag of the end date is ignored', () {
      expect(registrationOpen(DateTime(2026, 12, 20, 23, 30),
          now: ist(21, 0, 1)), isFalse);
      expect(registrationOpen(DateTime.utc(2026, 12, 20),
          now: ist(20, 23, 59)), isTrue);
    });

    test('QA: closed chip sits after approved/submitted/rejected branches', () {
      final s = File('${d}user_events_list_page/event_cards.dart')
          .readAsStringSync();
      final approved = s.indexOf("'approved'");
      final rejected = s.indexOf("'rejected'");
      final chip = s.indexOf('!eventRegistrationOpen(');
      expect(approved, greaterThan(0));
      expect(rejected, greaterThan(approved));
      expect(chip, greaterThan(rejected));
      expect(s.indexOf("'submitted'"), lessThan(chip));
    });
  });
}
