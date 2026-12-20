// Guest mode (App Review 5.1.1(v), 2026-12-20): logged-out users browse public
// events. These pin the event type labels and the date line on the guest card.

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/guest_pages/guest_events_page/guest_events_helpers.dart';

void main() {
  group('guestEventTypeLabel', () {
    test('known event types', () {
      expect(guestEventTypeLabel('Karting'), 'Karting');
      expect(guestEventTypeLabel('Karting_IAME'), 'Karting (IAME)');
      expect(guestEventTypeLabel('Racing'), 'Racing');
    });

    test('unknown type shows underscores as spaces', () {
      expect(guestEventTypeLabel('Two_Wheeler'), 'Two Wheeler');
    });

    test('empty or missing type is hidden', () {
      expect(guestEventTypeLabel(null), isNull);
      expect(guestEventTypeLabel(''), isNull);
      expect(guestEventTypeLabel('   '), isNull);
    });
  });

  group('guestEventDateLine', () {
    String fmt(DateTime d) => '${d.year}-${d.month}-${d.day}';

    test('start and end', () {
      expect(
        guestEventDateLine(DateTime(2027, 1, 12), DateTime(2027, 1, 14), fmt),
        '2027-1-12 - 2027-1-14',
      );
    });

    test('one-day event shows a single date', () {
      expect(
        guestEventDateLine(
            DateTime(2027, 1, 12, 8), DateTime(2027, 1, 12, 18), fmt),
        '2027-1-12',
      );
    });

    test('missing end date shows the start date', () {
      expect(guestEventDateLine(DateTime(2027, 1, 12), null, fmt), '2027-1-12');
    });

    test('missing start date hides the line', () {
      expect(guestEventDateLine(null, DateTime(2027, 1, 14), fmt), isNull);
    });
  });
}
