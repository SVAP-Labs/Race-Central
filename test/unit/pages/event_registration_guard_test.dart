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
    final s =
        File('${d}user_events_list_page/user_events_list_page_widget.dart')
            .readAsStringSync();
    expect(
        RegExp(r'upComingEventsItem\s*\.(eventUid|eventChampionship|'
                r'eventBanner|evenLateFeeDate|eventPColour|eventPText|'
                r'paymentQR)!')
            .hasMatch(s),
        isFalse);
    // Event details + Register both check the event first.
    expect('eventReadyForRegistration(upComingEventsItem)'.allMatches(s),
        hasLength(2));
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
}
