// Unit tests for lib/custom_code/actions/up_date_page_states_action.dart.
// Pure in-memory logic over KsKartingChecksDataRow (rows are built from maps,
// no Supabase call).

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/custom_code/actions/up_date_page_states_action.dart';

KsKartingChecksDataRow row(String sealingId, String code, bool? value) =>
    KsKartingChecksDataRow({
      'sealing_id': sealingId,
      'item_code': code,
      'boolean_value': value,
    });

/// All 21 codes T.1.1 .. T.7.3 set to [value] for [sealingId].
List<KsKartingChecksDataRow> allCodes(String sealingId, {bool value = true}) =>
    [
      for (var tab = 1; tab <= 7; tab++)
        for (var item = 1; item <= 3; item++)
          row(sealingId, 'T.$tab.$item', value),
    ];

const allFalse = [false, false, false, false, false, false, false];
const allTrue = [true, true, true, true, true, true, true];

void main() {
  test('null or empty rows -> seven false flags', () {
    expect(upDatePageStatesAction('s1', null), allFalse);
    expect(upDatePageStatesAction('s1', []), allFalse);
  });

  test('all codes true for the sealing -> all tabs true', () {
    expect(upDatePageStatesAction('s1', allCodes('s1')), allTrue);
  });

  test('rows of another sealing are ignored', () {
    expect(upDatePageStatesAction('s2', allCodes('s1')), allFalse);
    expect(
      upDatePageStatesAction('s1', [...allCodes('s2'), ...allCodes('s1')]),
      allTrue,
    );
  });

  test('all codes false -> all tabs false', () {
    expect(upDatePageStatesAction('s1', allCodes('s1', value: false)),
        allFalse);
  });

  test('a single missing code fails only its tab (index mapping)', () {
    // Index: 0 CrankCase(T.1), 1 BalanceShaft(T.2), 2 CrankShaft(T.3),
    // 3 Piston(T.4), 4 Cylinder(T.5), 5 InletSystem(T.6), 6 SquishGap(T.7).
    for (var tab = 1; tab <= 7; tab++) {
      final rows =
          allCodes('s1').where((r) => r.itemCode != 'T.$tab.2').toList();
      final expected = List<bool>.filled(7, true)..[tab - 1] = false;
      expect(upDatePageStatesAction('s1', rows), expected, reason: 'T.$tab');
    }
  });

  test('a false or null value fails the tab', () {
    final rows = allCodes('s1')
        .where((r) => r.itemCode != 'T.4.3' && r.itemCode != 'T.7.1')
        .toList()
      ..add(row('s1', 'T.4.3', false))
      ..add(row('s1', 'T.7.1', null));
    expect(upDatePageStatesAction('s1', rows),
        [true, true, true, false, true, true, false]);
  });

  test('duplicate rows: one true row for a code is enough', () {
    final rows = [...allCodes('s1'), row('s1', 'T.1.1', false)];
    expect(upDatePageStatesAction('s1', rows), allTrue);
  });

  test('extra unknown codes do not matter', () {
    final rows = [...allCodes('s1'), row('s1', 'T.8.1', false)];
    expect(upDatePageStatesAction('s1', rows), allTrue);
  });
}
