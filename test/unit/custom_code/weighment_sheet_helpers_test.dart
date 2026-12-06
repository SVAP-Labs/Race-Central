// WS4 (user 2026-12-06): Min Weight column of the weighment sheet. Pure rules
// + source checks on the action. No backend.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/custom_code/weighment_sheet_helpers.dart';

void main() {
  group('formatMinWeight', () {
    test('text with unit / spaces', () {
      expect(formatMinWeight('1030 Kg'), '1030');
      expect(formatMinWeight('906.67 Kg'), '906.67');
      expect(formatMinWeight(' 530 '), '530');
      expect(formatMinWeight('840Kgs'), '840');
      expect(formatMinWeight('840 kg.'), '840');
    });

    test('numbers: no trailing .0, at most 2 decimals', () {
      expect(formatMinWeight(530), '530');
      expect(formatMinWeight(530.0), '530');
      expect(formatMinWeight(906.5), '906.5');
      expect(formatMinWeight(906.678), '906.68');
      expect(formatMinWeight('530.00'), '530');
    });

    test('blank for null, empty, zero, unparseable', () {
      expect(formatMinWeight(null), '');
      expect(formatMinWeight(''), '');
      expect(formatMinWeight('   '), '');
      expect(formatMinWeight(0), '');
      expect(formatMinWeight('0'), '');
      expect(formatMinWeight(-5), '');
      expect(formatMinWeight('abc'), '');
      expect(formatMinWeight('SEAL-1234'), '');
      expect(formatMinWeight('840 / 850'), '');
    });
  });

  group('minWeightForEntry', () {
    test('category value wins over the scrutiny value', () {
      expect(
          minWeightForEntry(
              categoryMinWeight: 1030,
              categoryType: 'touring',
              scrutinyMinWeight: '840 Kg'),
          '1030');
      expect(
          minWeightForEntry(
              categoryMinWeight: 160,
              categoryType: 'karting',
              scrutinyMinWeight: '123456'),
          '160');
    });

    test('zero/null category → scrutiny value for f4/touring/onemake_4w', () {
      for (final type in ['f4', 'touring', 'onemake_4w', ' Touring ']) {
        expect(
            minWeightForEntry(
                categoryMinWeight: null,
                categoryType: type,
                scrutinyMinWeight: '906.67 Kg'),
            '906.67',
            reason: type);
        expect(
            minWeightForEntry(
                categoryMinWeight: 0,
                categoryType: type,
                scrutinyMinWeight: '840'),
            '840',
            reason: type);
      }
    });

    test('karting with a seal number in exhaust_org_seal → blank', () {
      expect(
          minWeightForEntry(
              categoryMinWeight: null,
              categoryType: 'karting',
              scrutinyMinWeight: '123456'),
          '');
    });

    test('2W / null / unknown type → blank', () {
      for (final type in ['onemake_2w', null, '', 'other']) {
        expect(
            minWeightForEntry(
                categoryMinWeight: 0,
                categoryType: type,
                scrutinyMinWeight: '530'),
            '',
            reason: '$type');
      }
    });

    test('no scrutiny row / unparseable scrutiny text → blank', () {
      expect(minWeightForEntry(categoryType: 'f4'), '');
      expect(
          minWeightForEntry(categoryType: 'f4', scrutinyMinWeight: 'NA'), '');
    });

    test('type set is exactly f4, touring, onemake_4w', () {
      expect(kMinWeightOnScrutinyFormTypes, {'f4', 'touring', 'onemake_4w'});
    });
  });

  group('generate_weighment_sheet.dart source', () {
    final src = File('lib/custom_code/actions/generate_weighment_sheet.dart')
        .readAsStringSync();

    test('uses the helpers and reads only SELECTs', () {
      expect(src, contains('minWeightForEntry('));
      expect(src, contains('scrutinyFormRecordsMinWeight('));
      expect(src, isNot(contains('Minimum Weight:')));
      expect(src, contains('textAlign: pw.TextAlign.center'));
      expect(
          src,
          contains(
              "'id, category_name, category_order, min_weight, category_type'"));
      expect(src, contains("'id, driver_id, category, entry_number'"));
      expect(src, contains("'registration_id, exhaust_org_seal'"));
      for (final write in ['.insert(', '.update(', '.upsert(', '.delete(']) {
        expect(src.contains(write), isFalse, reason: write);
      }
    });

    test('six columns: Min Weight before Meas Weight', () {
      final min = src.indexOf("'Min Weight (kgs)'");
      final meas = src.indexOf("'Meas Weight (kgs)'");
      expect(min, greaterThan(0));
      expect(meas, greaterThan(min));
      expect(src, contains('5: pw.FlexColumnWidth(2)'));
    });
  });
}
