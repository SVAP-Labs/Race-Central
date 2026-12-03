// IAME entry form helpers (PG page 4, step 1, 2026-11-28). Pure functions.

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_form_helpers.dart';

void main() {
  group('iameEntryFee (same rule as the "Entry Fee" line)', () {
    final lateDate = DateTime(2026, 12, 20);
    String? fee(DateTime now, [DateTime? late]) => iameEntryFee(
          entryFee: '17,700',
          lateEntryFee: '26,550',
          now: now,
          lateFeeDate: late,
        );

    test('before the late-fee date: entry fee', () {
      expect(fee(DateTime(2026, 11, 28), lateDate), '17,700');
      expect(fee(DateTime(2026, 12, 19, 23, 59), lateDate), '17,700');
    });
    test('from the late-fee date on: late entry fee', () {
      expect(fee(DateTime(2026, 12, 20), lateDate), '26,550');
      expect(fee(DateTime(2026, 12, 21), lateDate), '26,550');
    });
    test('no late-fee date: entry fee', () {
      expect(fee(DateTime(2030), null), '17,700');
    });
    test('late period without a late fee: entry fee (user 2026-12-04)', () {
      for (final late in [null, '', '  ']) {
        expect(
            iameEntryFee(
                entryFee: '17,700',
                lateEntryFee: late,
                now: DateTime(2026, 12, 21),
                lateFeeDate: lateDate),
            '17,700',
            reason: '$late');
      }
    });
  });

  group('iameTotalPayable', () {
    test('Winter Cup early total = 29,200 (the value saved before the fix)',
        () {
      expect(
        iameTotalPayable(
            entryOrLateFee: '17,700', tyreFee: '7,500', fuelFee: '4,000'),
        29200,
      );
    });
    test('late total', () {
      expect(
        iameTotalPayable(
            entryOrLateFee: '26,550', tyreFee: '7,500', fuelFee: '4,000'),
        38050,
      );
    });
    test('missing or unreadable fees count as 0 (no crash)', () {
      expect(
        iameTotalPayable(
            entryOrLateFee: 'Rs.23,600/-', tyreFee: null, fuelFee: ''),
        0,
      );
    });
  });

  test('formatIndianAmount groups like the page did', () {
    expect(formatIndianAmount(0), '0');
    expect(formatIndianAmount(950), '950');
    expect(formatIndianAmount(29200), '29,200');
    expect(formatIndianAmount(150000), '1,50,000');
    expect(formatIndianAmount(12345678), '1,23,45,678');
  });

  group('splitStoredPhone', () {
    test('code and number split at the first dash, any code length', () {
      expect(splitStoredPhone('+91-9876543210'),
          (code: '+91', number: '9876543210'));
      expect(splitStoredPhone('+971-501234567'),
          (code: '+971', number: '501234567'));
      expect(splitStoredPhone('+1-345-555-0100'),
          (code: '+1', number: '345-555-0100'));
    });
    test('no dash: whole value is the number, code +91', () {
      expect(
          splitStoredPhone('9876543210'), (code: '+91', number: '9876543210'));
    });
    test('empty or null: +91 and empty number', () {
      expect(splitStoredPhone(null), (code: '+91', number: ''));
      expect(splitStoredPhone(''), (code: '+91', number: ''));
    });
  });
}
