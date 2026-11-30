// Kart scrutiny form rules (PG (8a) 2026-11-29). Pure functions plus the
// missing-id page (no backend: the form refuses before any query).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:race_central/app_state.dart';
import 'package:race_central/components/app_empty_state.dart';
import 'package:race_central/pages/user_pages/01_vehicle_scrutiny_pages/kart_scrutinycheck/kart_scrutiny_helpers.dart';
import 'package:race_central/pages/user_pages/01_vehicle_scrutiny_pages/kart_scrutinycheck/kart_scrutinycheck_widget.dart';
import 'package:intl/intl.dart';

const _details = KartDetailsInput(
  chassisMake: 'Tony',
  chassisNumber: 'C1',
  mainEngineNumber: 'E1',
  mainEngineSealNumber: 'S1',
  spareEngineShared: true,
  spareEngineNumber: 'E2',
  spareEngineSealNumber: 'S2',
  spareEngineSharedWith: '12',
  ballastAvailable: false,
  ballastWeight: '',
  exhaustSerialNum: 'X1',
  exhaustRotaxNo: 'R1',
  exhaustOrgSeal: 'O1',
);

const _detailsData = {
  'chassis_make': 'Tony',
  'chassis_number': 'C1',
  'main_engine_number': 'E1',
  'main_engine_seal_number': 'S1',
  'spare_engine_shared': true,
  'spare_engine_number': 'E2',
  'spare_engine_seal_number': 'S2',
  'spare_engine_shared_with': '12',
  'ballast_available': false,
  'ballast_weight': '',
};

const _exhaustData = {
  'exhaust_serial_Num': 'X1',
  'exhaust_Rotax_No': 'R1',
  'exhaust_org_seal': 'O1',
};

const _checkColumns = [
  'chk_chassis',
  'chk_axle',
  'chk_wheels',
  'chk_steering',
  'chk_seat_fitment',
  'chk_bodyworks',
  'chk_bumper_front_fairing',
  'chk_exhaust',
  'chk_carburetor',
  'chk_battery',
  'chk_kill_switch',
  'chk_racing_nos',
  'chk_fuel_lines',
  'chk_transponder',
  'chk_chain_guard',
  'chk_ballast_fix',
  'chk_seat_mount',
];

void main() {
  group('kartScrutinyIdsPresent', () {
    test('both ids needed (null/empty/blank refused)', () {
      expect(kartScrutinyIdsPresent('k', 'r'), isTrue);
      for (final pair in [
        [null, 'r'],
        ['k', null],
        ['', 'r'],
        ['k', '  '],
        [null, null],
      ]) {
        expect(kartScrutinyIdsPresent(pair[0], pair[1]), isFalse,
            reason: '$pair');
      }
    });
  });

  group('kartCategoryHasExhaust', () {
    test('only the exact MicroMAX / MiniMAX names', () {
      expect(kartCategoryHasExhaust('MicroMAX'), isTrue);
      expect(kartCategoryHasExhaust('MiniMAX'), isTrue);
      for (final c in ['Micro MAX', 'microMAX', 'Junior', 'Mini', '', null]) {
        expect(kartCategoryHasExhaust(c), isFalse, reason: '$c');
      }
    });
  });

  group('signature (K7)', () {
    test('dismissed sheet keeps the signature drawn before', () {
      expect(kartSignatureAfterSheet('a.png', null), 'a.png');
      expect(kartSignatureAfterSheet('a.png', ''), 'a.png');
      expect(kartSignatureAfterSheet(null, null), isNull);
      expect(kartSignatureAfterSheet('a.png', 'b.png'), 'b.png');
    });
    test('save uses the drawn signature, else the saved one', () {
      expect(kartSignatureToSave('new', 'old'), 'new');
      expect(kartSignatureToSave(null, 'old'), 'old');
      expect(kartSignatureToSave('', 'old'), 'old');
      expect(kartSignatureToSave(null, null), isNull);
    });
  });

  test('kartScrutineerOk: kart AND driver OK', () {
    expect(kartScrutineerOk(kartOK: true, driverOK: true), isTrue);
    expect(kartScrutineerOk(kartOK: true, driverOK: false), isFalse);
    expect(kartScrutineerOk(kartOK: true, driverOK: null), isFalse);
    expect(kartScrutineerOk(kartOK: null, driverOK: true), isFalse);
  });

  test('check date format shows minutes, not the month (K5)', () {
    final d = DateTime(2026, 11, 29, 9, 7);
    expect(DateFormat(kKartCheckDateFormat).format(d), '2026-Nov-29 9:07 AM');
  });

  group('written data (same as the old inline maps)', () {
    test('driver Save Draft', () {
      expect(kartDriverDraftData(_details, category: 'Junior'), _detailsData);
      expect(kartDriverDraftData(_details, category: 'MicroMAX'),
          {..._detailsData, ..._exhaustData});
    });

    test('driver Submit adds isSubmited only', () {
      expect(kartDriverSubmitData(_details, category: 'Senior'),
          {..._detailsData, 'isSubmited': true});
      expect(kartDriverSubmitData(_details, category: 'MiniMAX'),
          {..._detailsData, 'isSubmited': true, ..._exhaustData});
    });

    test('scrutineer Save: checks, result, UTC time, name, signature', () {
      final checks = {for (final c in _checkColumns) c: c.length.isEven};
      final at = DateTime(2026, 11, 29, 15, 30);
      Map<String, dynamic> data(String? category) => kartScrutineerData(
            _details,
            category: category,
            checks: checks,
            passed: true,
            remarks: 'All OK',
            scrutinisedAt: at,
            scrutinisedBy: 'Scrutineer A',
            scruitneerSign: 'sign.png',
          );
      final base = {
        ..._detailsData,
        ...checks,
        'passed': true,
        'remarks': 'All OK',
        'scrutinised_at': at.toUtc().toIso8601String(),
        'scrutinised_by': 'Scrutineer A',
        'scruitneerSign': 'sign.png',
      };
      expect(data('Junior'), base);
      expect(data('MicroMAX'), {...base, ..._exhaustData});
      expect(data('Junior').containsKey('isSubmited'), isFalse);
      expect(data('Junior')['scrutinised_at'], endsWith('Z'));
      expect(DateTime.parse(data('Junior')['scrutinised_at'] as String),
          at.toUtc());
      expect(data('Junior').keys.where((k) => k.startsWith('chk_')).length,
          17);
    });
  });

  group('form page', () {
    Future<void> pumpForm(WidgetTester tester,
        {String? kartId, String? registrationId}) async {
      // FFAppState is a singleton: provide it without letting the provider
      // dispose it between tests.
      FFAppState.reset();
      await tester.pumpWidget(
        ChangeNotifierProvider<FFAppState>.value(
          value: FFAppState(),
          child: MaterialApp(
            home: KartScrutinycheckWidget(
              kartScrutinyID: kartId,
              eventRegistrationID: registrationId,
              category: 'Junior',
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('missing kart scrutiny id: message, no form', (tester) async {
      await pumpForm(tester, kartId: null, registrationId: 'r1');
      expect(find.byType(AppEmptyState), findsOneWidget);
      expect(find.text(kKartScrutinyMissingIdTitle), findsOneWidget);
      expect(find.text('Save Scrutiny Check'), findsNothing);
      expect(find.text('Kart Scrutiny Check'), findsOneWidget);
    });

    testWidgets('empty registration id: message, no form', (tester) async {
      await pumpForm(tester, kartId: 'k1', registrationId: ' ');
      expect(find.text(kKartScrutinyMissingIdMessage), findsOneWidget);
      expect(find.text('Submit for Scrutiny'), findsNothing);
    });
  });
}
