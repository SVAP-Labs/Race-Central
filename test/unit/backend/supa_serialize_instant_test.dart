// B3 (approved 2026-12-07): times written to timestamptz columns carry the
// offset (UTC 'Z'), so Postgres stores the real instant instead of reading a
// local wall clock as UTC (5h30 late in India). Wall-clock columns (dob,
// sealDate, date columns) keep `supaSerialize<DateTime>` (no offset).
// Pure helper + payload builders + source pins on inline widget sites.
// The local time zone can't be forced in `flutter test`, so instants are
// compared with isAtSameMomentAs and the 'Z' suffix, not the clock text.
// Option 1 (user 2026-12-07): date-only payment picks (paid_at,
// tyre_PaymentTime) go out as UTC midnight of the picked day
// (`supaSerializeDay`), so UTC readers show the picked day.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/backend/supabase/supabase.dart'
    show EventRegistrationsRow, supaSerialize, supaSerializeDay,
        supaSerializeInstant;
import 'package:race_central/backend/user_setup.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_form_helpers.dart';

void _expectInstant(Object? out, DateTime input) {
  expect(out, isA<String>());
  final text = out as String;
  expect(text.endsWith('Z'), isTrue, reason: 'must carry the UTC offset');
  expect(DateTime.parse(text).isAtSameMomentAs(input), isTrue);
}

/// Source with all whitespace removed (generated code wraps lines freely).
String _flat(String path) =>
    File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), '');

int _count(String haystack, String needle) =>
    needle.allMatches(haystack).length;

void main() {
  group('supaSerializeInstant', () {
    test('local time -> UTC with Z, same instant', () {
      final local = DateTime(2026, 12, 7, 14, 30);
      final out = supaSerializeInstant(local);
      _expectInstant(out, local);
      // 14:30 at +05:30 is 09:00Z; in any zone the text is the UTC form.
      expect(out, local.toUtc().toIso8601String());
      if (local.timeZoneOffset == const Duration(hours: 5, minutes: 30)) {
        expect(out, '2026-12-07T09:00:00.000Z');
      }
    });

    test('UTC input is unchanged', () {
      final utc = DateTime.utc(2026, 12, 7, 9);
      expect(supaSerializeInstant(utc), '2026-12-07T09:00:00.000Z');
    });

    test('null -> null', () {
      expect(supaSerializeInstant(null), isNull);
    });
  });

  group('supaSerializeDay (date-only picks, option 1)', () {
    test('picked local midnight -> UTC midnight of the same day', () {
      // Picker result in IST is local midnight (= previous day 18:30Z).
      expect(supaSerializeDay(DateTime(2026, 12, 1)),
          '2026-12-01T00:00:00.000Z');
    });

    test('23:59 local stays the same day', () {
      expect(supaSerializeDay(DateTime(2026, 12, 1, 23, 59, 59)),
          '2026-12-01T00:00:00.000Z');
    });

    test('UTC input uses the local calendar day', () {
      final utc = DateTime.utc(2026, 12, 1, 12);
      final local = utc.toLocal();
      expect(supaSerializeDay(utc),
          DateTime.utc(local.year, local.month, local.day).toIso8601String());
    });

    test('null -> null', () {
      expect(supaSerializeDay(null), isNull);
    });

    test('old-bug row (no offset, wall clock) re-saves to the same day', () {
      final row = EventRegistrationsRow({'paid_at': '2026-12-01T00:00:00'});
      expect(supaSerializeDay(row.paidAt), '2026-12-01T00:00:00.000Z');
    });

    test('round trip is stable (read back from DB, re-saved)', () {
      const stored = '2026-12-01T00:00:00+00:00'; // PostgREST timestamptz
      final row = EventRegistrationsRow(
          {'paid_at': stored, 'tyre_PaymentTime': stored});
      final offset = row.paidAt!.timeZoneOffset;
      // India / Sri Lanka (+05:30) and any zone >= UTC keep the day; a
      // browser west of UTC would see the previous day (not a target).
      if (offset >= Duration.zero) {
        final once = supaSerializeDay(row.paidAt);
        expect(once, '2026-12-01T00:00:00.000Z');
        final again = supaSerializeDay(
            EventRegistrationsRow({'paid_at': once}).paidAt);
        expect(again, once);
        expect(supaSerializeDay(row.tyrePaymentTime), once);
      }
      if (offset == const Duration(hours: 5, minutes: 30)) {
        expect(row.paidAt!.hour, 5);
        expect(row.paidAt!.minute, 30);
      }
    });
  });

  group('supaSerialize<DateTime> unchanged (wall-clock columns)', () {
    test('DOB stays local midnight, no offset, no day shift', () {
      expect(supaSerialize<DateTime>(DateTime(1990, 5, 17)),
          '1990-05-17T00:00:00.000');
    });
    test('sealDate-style local time keeps its wall clock', () {
      expect(supaSerialize<DateTime>(DateTime(2026, 12, 7, 14, 30)),
          '2026-12-07T14:30:00.000');
    });
  });

  group('payload builders (payment dates = day, others = instant)', () {
    final picked = DateTime(2026, 12, 1, 18, 45);
    final now = DateTime(2026, 12, 7, 14, 30, 15);

    test('MECO entry fee paid_at', () {
      final data = mecoEntryFeeData(
          paymentMode: 'UPI Payment',
          paidAt: picked,
          reference: 'R',
          amount: '1');
      expect(data['paid_at'], '2026-12-01T00:00:00.000Z');
    });

    test('MECO tyre Save tyre_PaymentTime', () {
      final data = mecoTyreSaveData(
          paymentMode: 'UPI Payment',
          utr: 'U',
          paymentTime: picked,
          amount: '1',
          remarks: '');
      expect(data['tyre_PaymentTime'], '2026-12-01T00:00:00.000Z');
    });

    test('MECO Submit tyre_PaymentTime + registered_at', () {
      final data = mecoSubmitData(
          paymentMode: 'UPI Payment',
          utr: 'U',
          paymentTime: picked,
          amount: '1',
          remarks: '',
          now: now);
      expect(data['tyre_PaymentTime'], '2026-12-01T00:00:00.000Z');
      _expectInstant(data['registered_at'], now);
    });

    test('MECO insert registered_at left as before (trigger stamps it)', () {
      final data = mecoNewEntryData(
          driverId: 'd',
          eventId: 'e',
          category: 'c',
          teamName: null,
          championshipId: null,
          now: now);
      expect(data['registered_at'], '2026-12-07T14:30:15.000');
    });

    test('signup app_users.created_at', () {
      final row = newAppUserRowData(
          firebaseUid: 'u',
          email: 'e@x.com',
          role: UserRole.Driver,
          createdAt: now);
      _expectInstant(row['created_at'], now);
    });
  });

  group('inline widget sites (source pins)', () {
    test('IAME Save + Submit: paid_at and tyre_PaymentTime use the day helper',
        () {
      final src = _flat('lib/pages/user_pages/iame_pages/iame_registration/'
          'iame_registration_widget.dart');
      expect(_count(src, "'paid_at':supaSerializeDay("), 2);
      expect(_count(src, "'tyre_PaymentTime':supaSerializeDay("), 2);
      expect(src.contains("'paid_at':supaSerializeInstant("), isFalse);
      expect(src.contains("'tyre_PaymentTime':supaSerializeInstant("), isFalse);
      expect(
          _count(src,
              "'registered_at':getCurrentTimestamp.toUtc().toIso8601String()"),
          1);
      expect(src.contains("'paid_at':supaSerialize<"), isFalse);
      expect(src.contains("'tyre_PaymentTime':supaSerialize<"), isFalse);
    });

    test('sealing created_at uses the helper (create 1, re-seal 2)', () {
      const base = 'lib/pages/scruitneer_pages/sealing_pages/components/';
      final create = _flat('${base}create_karting_component/'
          'create_karting_component_widget.dart');
      final reseal = _flat('${base}re_seal_karting_component/'
          're_seal_karting_component_widget.dart');
      const fixed = "'created_at':supaSerializeInstant(getCurrentTimestamp)";
      expect(_count(create, fixed), 1);
      expect(_count(reseal, fixed), 2);
      for (final src in [create, reseal]) {
        expect(src.contains("'created_at':supaSerialize<DateTime>"), isFalse);
      }
    });

    test('wall-clock columns keep supaSerialize<DateTime>', () {
      expect(
          _flat('lib/pages/scruitneer_pages/sealing_pages/engine_seal_page/'
                  'engine_seal_page_widget.dart')
              .contains("'sealDate':supaSerialize<DateTime>("),
          isTrue);
      for (final path in [
        'lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart',
        'lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart',
      ]) {
        expect(_flat(path).contains("'dob':supaSerialize<DateTime>("), isTrue,
            reason: path);
      }
    });
  });
}
