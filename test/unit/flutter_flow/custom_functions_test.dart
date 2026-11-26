// Unit tests for lib/flutter_flow/custom_functions.dart.
//
// Pure logic only: no Supabase/Firebase calls happen in these functions.
// Tests pin CURRENT behaviour. Cases marked `// BUG?:` assert behaviour that
// looks wrong; they are reported to the orchestrator, not fixed here.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/custom_functions.dart';
import 'package:race_central/flutter_flow/uploaded_file.dart';

void main() {
  group('sessionTime', () {
    test('returns "0" when either time is null', () {
      final t = DateTime(2026, 1, 1, 10);
      expect(sessionTime(null, t), '0');
      expect(sessionTime(t, null), '0');
      expect(sessionTime(null, null), '0');
    });

    test('returns whole minutes between start and end', () {
      expect(
        sessionTime(DateTime(2026, 1, 1, 10, 0), DateTime(2026, 1, 1, 10, 45)),
        '45',
      );
      expect(
        sessionTime(DateTime(2026, 1, 1, 9, 0), DateTime(2026, 1, 1, 11, 30)),
        '150',
      );
    });

    test('truncates partial minutes', () {
      expect(
        sessionTime(
          DateTime(2026, 1, 1, 10, 0, 0),
          DateTime(2026, 1, 1, 10, 0, 59),
        ),
        '0',
      );
      expect(
        sessionTime(
          DateTime(2026, 1, 1, 10, 0, 0),
          DateTime(2026, 1, 1, 10, 1, 59),
        ),
        '1',
      );
    });

    test('equal times give "0"', () {
      final t = DateTime(2026, 1, 1, 10);
      expect(sessionTime(t, t), '0');
    });

    test('end before start gives a negative number of minutes', () {
      expect(
        sessionTime(DateTime(2026, 1, 1, 11), DateTime(2026, 1, 1, 10)),
        '-60',
      );
    });

    test('spans midnight', () {
      expect(
        sessionTime(DateTime(2026, 1, 1, 23, 30), DateTime(2026, 1, 2, 0, 15)),
        '45',
      );
    });
  });

  group('calculateAge', () {
    final now = DateTime.now();

    test('null date of birth returns 0', () {
      expect(calculateAge(null), 0);
    });

    test('birthday already reached this year (yesterday)', () {
      final yesterday = now.subtract(const Duration(days: 1));
      final dob = DateTime(yesterday.year - 20, yesterday.month, yesterday.day);
      // Turned 20 yesterday. Skip the Feb-29 roll-over edge (DateTime
      // normalises an invalid Feb 29 to Mar 1).
      if (dob.month == yesterday.month && dob.day == yesterday.day) {
        expect(calculateAge(dob), 20);
      }
    });

    test('birthday is today counts as a full year', () {
      final dob = DateTime(now.year - 18, now.month, now.day);
      if (dob.month == now.month && dob.day == now.day) {
        expect(calculateAge(dob), 18);
      }
    });

    test('birthday later today (time ignored) still counts', () {
      final dob = DateTime(now.year - 18, now.month, now.day, 23, 59);
      if (dob.month == now.month && dob.day == now.day) {
        expect(calculateAge(dob), 18);
      }
    });

    test('birthday not reached yet this year (tomorrow)', () {
      final tomorrow = now.add(const Duration(days: 1));
      final dob = DateTime(tomorrow.year - 18, tomorrow.month, tomorrow.day);
      if (dob.month == tomorrow.month && dob.day == tomorrow.day) {
        // Turns 18 tomorrow -> still 17 today.
        expect(calculateAge(dob), 17);
      }
    });

    test('born today is 0', () {
      expect(calculateAge(DateTime(now.year, now.month, now.day)), 0);
    });

    // BUG?: a future date of birth returns a negative age instead of being
    // rejected (e.g. a typo in the year). Pinned as current behaviour.
    test('future date of birth returns a negative age', () {
      final dob = DateTime(now.year + 5, 1, 1);
      final age = calculateAge(dob)!;
      expect(age, lessThan(0));
    });
  });

  group('getEntryNumbers', () {
    test('null category returns empty list', () {
      expect(getEntryNumbers(null), isEmpty);
    });

    test('unknown category returns empty list', () {
      expect(getEntryNumbers('Rotax'), isEmpty);
      expect(getEntryNumbers(''), isEmpty);
    });

    // BUG?: the input is lower-cased (`category.toLowerCase()`) and then
    // compared with mixed-case literals ('MicroMAX', 'MiniMAX', ...), so no
    // category ever matches and the function ALWAYS returns []. Expected e.g.
    // 'MicroMAX' -> '1'..'50', 'MiniMAX' -> '51'..'99', 'JuniorMAX' ->
    // '101'..'150', 'SeniorMAX' -> '151'..'199'.
    test('known IAME categories currently return empty list', () {
      for (final c in [
        'MicroMAX',
        'MiniMAX',
        'JuniorMAX',
        'SeniorMAX',
        'micromax',
        ' MicroMAX ',
      ]) {
        expect(getEntryNumbers(c), isEmpty, reason: c);
      }
    });
  });

  group('addAllToDropdown', () {
    test('prepends ALL to an empty list', () {
      expect(addAllToDropdown([], null), ['ALL']);
    });

    test('prepends ALL and keeps order', () {
      expect(addAllToDropdown(['Micro', 'Mini', 'Senior'], 'name'),
          ['ALL', 'Micro', 'Mini', 'Senior']);
    });

    test('keeps duplicates and empty strings as given', () {
      expect(addAllToDropdown(['A', 'A', ''], null), ['ALL', 'A', 'A', '']);
    });

    test('does not de-duplicate an existing ALL', () {
      expect(addAllToDropdown(['ALL', 'X'], null), ['ALL', 'ALL', 'X']);
    });

    test('returns a new list (input not mutated)', () {
      final input = ['X'];
      addAllToDropdown(input, null);
      expect(input, ['X']);
    });
  });

  group('formatRacePosition', () {
    test('null gives "-"', () {
      expect(formatRacePosition(null), '-');
    });

    test('a normal position is returned as-is', () {
      expect(formatRacePosition('1'), '1');
      expect(formatRacePosition('12'), '12');
    });

    // BUG?: the parameter is a String but it is compared with int constants
    // (0, -1, -2, -3, -4). A String never equals an int, so these branches are
    // dead: '0' should give '-', '-1' 'DNF', '-2' 'DQ', '-3' 'DNS', '-4' 'X',
    // but the raw string is returned instead.
    test('special codes are currently returned unchanged', () {
      expect(formatRacePosition('0'), '0');
      expect(formatRacePosition('-1'), '-1');
      expect(formatRacePosition('-2'), '-2');
      expect(formatRacePosition('-3'), '-3');
      expect(formatRacePosition('-4'), '-4');
    });

    test('empty string is returned unchanged', () {
      expect(formatRacePosition(''), '');
    });
  });

  group('isPDF', () {
    test('null file returns null', () {
      expect(isPDF(null), isNull);
    });

    test('file without a name returns null', () {
      expect(isPDF(const FFUploadedFile()), isNull);
    });

    test('detects .pdf case-insensitively', () {
      expect(isPDF(FFUploadedFile(name: 'licence.pdf', bytes: Uint8List(0))),
          isTrue);
      expect(isPDF(const FFUploadedFile(name: 'LICENCE.PDF')), isTrue);
    });

    test('other extensions return false', () {
      expect(isPDF(const FFUploadedFile(name: 'photo.jpg')), isFalse);
      expect(isPDF(const FFUploadedFile(name: 'file.pdf.png')), isFalse);
      expect(isPDF(const FFUploadedFile(name: 'pdf')), isFalse);
    });
  });

  group('isUrlPDF', () {
    test('true when the URL contains .pdf (any case, with query)', () {
      expect(isUrlPDF('https://x.supabase.co/storage/v1/doc.pdf'), isTrue);
      expect(isUrlPDF('https://host/DOC.PDF?token=abc'), isTrue);
    });

    test('false for image URLs', () {
      expect(isUrlPDF('https://host/photo.png'), isFalse);
      expect(isUrlPDF(''), isFalse);
    });

    // BUG?: substring match, so a '.pdf' anywhere (host name, folder) counts.
    test('substring match gives a false positive', () {
      expect(isUrlPDF('https://files.pdfhost.com/photo.png'), isTrue);
    });

    // BUG?: parameter is nullable but the body uses `inputUrlString!`, so a
    // null URL throws instead of returning false.
    test('null URL throws', () {
      expect(() => isUrlPDF(null), throwsA(isA<TypeError>()));
    });
  });

  group('calculateMinimumWeight', () {
    group('fixed-weight categories (CC ignored)', () {
      test('JK Tyre Levitas Cup variants -> 840 Kg', () {
        for (final name in [
          'JK Tyre Levitas Cup - Media Category',
          'JK Tyre Levitas Cup - Gentleman Category',
          'JK Tyre Levitas Cup - Rookie Category',
          'JK Tyre Levitas Cup',
          'Levitas',
          'LEVITAS',
        ]) {
          expect(calculateMinimumWeight(name, '', null), '840 Kg',
              reason: name);
        }
      });

      test('LGB F4 variants -> 535 Kg', () {
        for (final name in [
          'LGB_F4',
          'LGB F4',
          'LGB-F4',
          'Formula LGB F4',
          'Formula LGB F4 Rookie',
          'Formula LBG F4 Rookie',
        ]) {
          expect(calculateMinimumWeight(name, '0', true), '535 Kg',
              reason: name);
        }
      });

      test('F1300 -> 530 Kg', () {
        expect(calculateMinimumWeight('F1300', '', null), '530 Kg');
        expect(calculateMinimumWeight('F1300 Novice Cup', 'abc', false),
            '530 Kg');
      });
    });

    group('unknown / empty category', () {
      test('empty or blank name -> null', () {
        expect(calculateMinimumWeight('', '1598', false), isNull);
        expect(calculateMinimumWeight('   ', '1598', false), isNull);
      });

      test('unknown name -> null (no partial matching)', () {
        expect(calculateMinimumWeight('Rotax Max', '125', false), isNull);
        expect(calculateMinimumWeight('ITC Pro', '1598', false), isNull);
        expect(calculateMinimumWeight('Levitas Cup Media', '', false), isNull);
      });
    });

    group('ISTC table', () {
      test('naturally aspirated boundaries', () {
        expect(calculateMinimumWeight('ISTC', '1000', false), '880 Kg');
        expect(calculateMinimumWeight('ISTC', '1389', false), '880 Kg');
        expect(calculateMinimumWeight('ISTC', '1390', false), '930 Kg');
        expect(calculateMinimumWeight('ISTC', '1609', false), '930 Kg');
        expect(calculateMinimumWeight('ISTC', '2009', false), '980 Kg');
        expect(calculateMinimumWeight('ISTC', '2409', false), '1030 Kg');
        expect(calculateMinimumWeight('ISTC', '2809', false), '1080 Kg');
        expect(calculateMinimumWeight('ISTC', '3210', false), '1130 Kg');
        expect(calculateMinimumWeight('ISTC', '3211', false), isNull);
      });

      test('null isTurbo means naturally aspirated', () {
        expect(calculateMinimumWeight('ISTC', '1389', null), '880 Kg');
      });

      test('turbo boundaries', () {
        expect(calculateMinimumWeight('ISTC', '926', true), '930 Kg');
        expect(calculateMinimumWeight('ISTC', '927', true), '980 Kg');
        expect(calculateMinimumWeight('ISTC', '1072', true), '980 Kg');
        expect(calculateMinimumWeight('ISTC', '1339', true), '1030 Kg');
        expect(calculateMinimumWeight('ISTC', '1606', true), '1080 Kg');
        expect(calculateMinimumWeight('ISTC', '1873', true), '1130 Kg');
        expect(calculateMinimumWeight('ISTC', '2140', true), '1180 Kg');
        expect(calculateMinimumWeight('ISTC', '2141', true), isNull);
      });

      test('name aliases', () {
        for (final name in [
          'IST',
          'istc',
          'Indian Super Touring Cars',
          'Indian Super Touring Cars (ISTC)',
        ]) {
          expect(calculateMinimumWeight(name, '1389', false), '880 Kg',
              reason: name);
        }
      });

      test('fractional CC just above a limit moves up a band', () {
        expect(calculateMinimumWeight('ISTC', '1389.5', false), '930 Kg');
      });
    });

    group('formula categories', () {
      test('ITC = CC / 1.55, 2 decimals', () {
        expect(calculateMinimumWeight('ITC', '1598', false), '1030.97 Kg');
        expect(
            calculateMinimumWeight('Indian Touring Cars (ITC)', '1550', true),
            '1000.00 Kg');
      });

      test('IJTC = CC / 1.65', () {
        expect(calculateMinimumWeight('IJTC', '1598', false), '968.48 Kg');
        expect(calculateMinimumWeight('Indian Junior Touring Cars', '1650',
                null),
            '1000.00 Kg');
      });

      test('Super Stock NA = CC / 1.5', () {
        expect(calculateMinimumWeight('Super Stock', '1598', false),
            '1065.33 Kg');
        expect(calculateMinimumWeight('SS', '1500', null), '1000.00 Kg');
      });

      test('Super Stock turbo = CC x 1.7 / 1.45', () {
        expect(calculateMinimumWeight('Super Stock (SS)', '1500', true),
            '1758.62 Kg');
      });
    });

    group('CC parsing', () {
      test('strips non-numeric characters', () {
        expect(calculateMinimumWeight('ITC', '1,598 cc', false), '1030.97 Kg');
        expect(calculateMinimumWeight('ITC', ' 1598 ', false), '1030.97 Kg');
      });

      test('empty, zero or unparsable CC -> null for CC categories', () {
        expect(calculateMinimumWeight('ITC', '', false), isNull);
        expect(calculateMinimumWeight('ITC', '0', false), isNull);
        expect(calculateMinimumWeight('ITC', 'abc', false), isNull);
        expect(calculateMinimumWeight('ITC', '1.598.5', false), isNull);
        expect(calculateMinimumWeight('ISTC', '', true), isNull);
      });

      test('minus sign is stripped, so negative CC is treated as positive',
          () {
        expect(calculateMinimumWeight('ITC', '-1598', false), '1030.97 Kg');
      });
    });
  });

  group('weightStatus', () {
    test('missing, empty, non-numeric or zero -> PENDING', () {
      expect(weightStatus(null, 150), 'PENDING');
      expect(weightStatus('', 150), 'PENDING');
      expect(weightStatus('   ', 150), 'PENDING');
      expect(weightStatus('abc', 150), 'PENDING');
      expect(weightStatus('0', 150), 'PENDING');
      expect(weightStatus('0.0', 150), 'PENDING');
      expect(weightStatus('150 kg', 150), 'PENDING');
    });

    test('negative -> INVALID', () {
      expect(weightStatus('-1', 150), 'INVALID');
    });

    test('upper limit is 9000 kg', () {
      expect(weightStatus('9000', null), 'OK');
      expect(weightStatus('9000.01', null), 'INVALID');
      expect(weightStatus('Infinity', null), 'INVALID');
    });

    // BUG?: the doc comment says "INVALID (outside 0-5000 kg)" but the code
    // uses 9000; 6000 kg is currently OK. Code and comment disagree.
    test('6000 kg is OK (doc comment says 5000 limit)', () {
      expect(weightStatus('6000', null), 'OK');
    });

    test('below minimum -> UNDER, at/above -> OK', () {
      expect(weightStatus('149.9', 150), 'UNDER');
      expect(weightStatus('150', 150), 'OK');
      expect(weightStatus('150.1', 150), 'OK');
      expect(weightStatus(' 149 ', 150), 'UNDER');
    });

    test('no or non-positive minimum -> OK', () {
      expect(weightStatus('10', null), 'OK');
      expect(weightStatus('10', 0), 'OK');
      expect(weightStatus('10', -5), 'OK');
    });

    // BUG?: "NaN" parses to double.nan, which fails every comparison and so
    // falls through to OK.
    test('NaN input is OK', () {
      expect(weightStatus('NaN', 150), 'OK');
    });
  });
}
