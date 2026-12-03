// SC2 (user 2026-12-03): F4 template for every `f4` category, Touring template
// for the rest, check items read by the form's column. Pure rules + source
// checks on the two sheet actions. No backend.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/custom_code/scrutiny_sheet_spec.dart';

void main() {
  final touring = scrutinySheetSpec(ScrutinySheetLayout.touring);
  final f4 = scrutinySheetSpec(ScrutinySheetLayout.f4);

  test('layout: only f4 gets the F4 sheet', () {
    expect(scrutinySheetLayoutFor('f4'), ScrutinySheetLayout.f4);
    expect(scrutinySheetLayoutFor(' F4 '), ScrutinySheetLayout.f4);
    for (final t in [
      'touring',
      'onemake_4w',
      'onemake_2w',
      'karting',
      '',
      null
    ]) {
      expect(scrutinySheetLayoutFor(t), ScrutinySheetLayout.touring,
          reason: '$t');
    }
  });

  test('Touring: template items in template order', () {
    expect(touring.left.map((i) => i?.label), [
      'Competition No sticker',
      'Competitor name sticker',
      'Advertisement sticker',
      'Emergency cut off sticker',
      'Rear view mirror',
      'Wind screen wash & wipe',
      'Starter',
      'Circuit breaker',
      'Towing Eye & Arrow marking',
      'Driver door openable IN & OUT',
      'Window glass safety film',
      'Wind screen lamination',
    ]);
    expect(touring.right.map((i) => i?.label), [
      'Seat fixing',
      'Seat belt fixing & condition',
      'Rollcage construction',
      'Roll bar padding',
      'Fire extinguisher fixing & validity',
      'Ballast fixing',
      'Fuel hose & clips',
      'Battery fixing is it secure',
      'Fire wall & Bulk head',
      'Oil catch can',
      null,
      null,
    ]);
    expect(touring.rightStartNumber, 13);
    expect(touring.thirdRightLabel, 'Turbo/Restrictor Seal No');
    expect(touring.scrutineerSignatureInMiddle, isFalse);
  });

  test('Touring: each item reads the column its form item writes', () {
    // Touring / Levitas form: column -> form item (printable-sheets.md).
    final byLabel = {
      for (final i in [...touring.left, ...touring.right].whereType<ScrutinyCheckItem>())
        i.label: i.column
    };
    expect(byLabel, {
      'Competition No sticker': 'chk_racing_nos',
      'Competitor name sticker': 'chk_axle',
      'Advertisement sticker': 'chk_steering',
      'Emergency cut off sticker': 'chk_wheels',
      'Rear view mirror': 'chk_chassis',
      'Wind screen wash & wipe': 'chk_transponder',
      'Starter': 'chk_exhaust',
      'Circuit breaker': 'chk_kill_switch',
      'Towing Eye & Arrow marking': 'chk_19',
      'Driver door openable IN & OUT': 'chk_20',
      'Window glass safety film': 'chk_carburetor',
      'Wind screen lamination': 'chk_18',
      'Seat fixing': 'chk_seat_fitment',
      'Seat belt fixing & condition': 'chk_seat_mount',
      'Rollcage construction': 'chk_bodyworks',
      'Roll bar padding': 'chk_bumper_front_fairing',
      'Fire extinguisher fixing & validity': 'chk_22',
      'Ballast fixing': 'chk_ballast_fix',
      'Fuel hose & clips': 'chk_fuel_lines',
      'Battery fixing is it secure': 'chk_battery',
      'Fire wall & Bulk head': 'chk_21',
      'Oil catch can': 'chk_chain_guard',
    });
  });

  test('F4: the 16 template items, each on the F4 form column', () {
    expect(f4.checkRows, 10);
    expect(f4.rightStartNumber, 9);
    final items = [...f4.left, ...f4.right].whereType<ScrutinyCheckItem>();
    expect({for (final i in items) i.label: i.column}, {
      'Rear view mirrors': 'chk_chassis',
      'Competition No sticker': 'chk_racing_nos',
      'Competitor name sticker': 'chk_axle',
      'Emergency cut off sticker': 'chk_wheels',
      'Advertisement sticker': 'chk_steering',
      'Fuel hose and hose clips': 'chk_fuel_lines',
      'Battery fixing is it secure': 'chk_battery',
      'Oil catch can': 'chk_chain_guard',
      'Seat fixing': 'chk_seat_fitment',
      'Seat belt fixing & condition': 'chk_seat_mount',
      'Ballast fixing': 'chk_ballast_fix',
      'Roll bar construction': 'chk_bodyworks',
      'Driver helmet (2" clearance)': 'chk_bumper_front_fairing',
      'Starter': 'chk_exhaust',
      'Brake/Rain light': 'chk_carburetor',
      'Circuit breaker': 'chk_kill_switch',
    });
    expect(f4.left.sublist(8), [null, null]);
    expect(f4.right.sublist(8), [null, null]);
    expect(f4.thirdRightLabel, 'ECU Number');
    expect(f4.scrutineerSignatureInMiddle, isTrue);
  });

  test('no column used twice on one sheet', () {
    for (final spec in [touring, f4]) {
      final cols = [...spec.left, ...spec.right]
          .whereType<ScrutinyCheckItem>()
          .map((i) => i.column)
          .toList();
      expect(cols.toSet(), hasLength(cols.length));
    }
  });

  test('homologation split', () {
    expect(splitHomologation('422006 Honda City Gen-5'),
        ('422006', 'Honda City Gen-5'));
    expect(splitHomologation('418001 LGB 1300'), ('418001', 'LGB 1300'));
    expect(splitHomologation('TDF41701 Toyoto Etios Liva'),
        ('TDF41701', 'Toyoto Etios Liva'));
    expect(splitHomologation('TDF425001 LEVITAS CUP'),
        ('TDF425001', 'LEVITAS CUP'));
    expect(splitHomologation('Honda Jazz'), ('', 'Honda Jazz'));
    expect(splitHomologation(''), ('', ''));
  });

  test('ticks: all when scrutiny OK, none otherwise', () {
    expect(scrutinySheetTicks(touring.right, passed: true),
        [...List.filled(10, true), false, false]);
    expect(scrutinySheetTicks(touring.left, passed: false),
        List.filled(12, false));
    expect(scrutinySheetTicks(f4.left, passed: true),
        [...List.filled(8, true), false, false]);
  });

  test('both actions use the shared spec', () {
    for (final f in [
      'lib/custom_code/actions/generate_scrutiny_sheet_pdf.dart',
      'lib/custom_code/actions/generate_scrutiny_sheet_excel.dart',
    ]) {
      final s = File(f).readAsStringSync();
      for (final part in [
        'scrutinySheetLayoutFor(',
        'scrutinySheetSpec(layout)',
        'scrutinySheetTicks(spec.left',
        'scrutinySheetTicks(spec.right',
        'splitHomologation(',
        "'category_type'",
      ]) {
        expect(s, contains(part), reason: '$f: $part');
      }
      expect(s, isNot(contains('chkCols')), reason: f);
      // Category name only, no category boxes.
      expect(s, isNot(contains('scrutinySheetChoice')), reason: f);
    }
  });
}
