// Guest mode (App Review 5.1.1(v), 2026-12-20): logged-out users browse public
// events. These pin the date line on the guest card.

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/guest_pages/guest_events_page/guest_events_helpers.dart';

void main() {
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
