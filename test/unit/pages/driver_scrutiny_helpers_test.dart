// PG 9 (2026-11-29): driver scrutiny forms (adult JK 4W, kart MECO/IAME,
// two-wheeler RE). Pure rules + the missing-id page (the forms refuse before
// any query, so no backend is touched).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:race_central/app_state.dart';
import 'package:race_central/backend/supabase/database/database.dart';
import 'package:race_central/pages/user_pages/02_driver_scruitny_pages/adult_driver_scrutinycheck/adult_driver_scrutinycheck_widget.dart';
import 'package:race_central/pages/user_pages/02_driver_scruitny_pages/driver_scrutiny_helpers.dart';
import 'package:race_central/pages/user_pages/02_driver_scruitny_pages/kart_driver_scrutinycheck/kart_driver_scrutinycheck_widget.dart';
import 'package:race_central/pages/user_pages/02_driver_scruitny_pages/two_wheel_driver_scrutinycheck/two_wheel_driver_scrutinycheck_widget.dart';

void main() {
  group('driverScrutinyIdsOk (DS9: no unfiltered load/save)', () {
    test('both ids set → ok', () {
      expect(
          driverScrutinyIdsOk(driverScrutinyId: 'd1', eventRegistrationId: 'r1'),
          isTrue);
    });

    test('a null / empty / blank id → refused', () {
      for (final (d, r) in [
        (null, 'r1'),
        ('d1', null),
        ('', 'r1'),
        ('d1', ''),
        (' ', 'r1'),
        (null, null),
      ]) {
        expect(
            driverScrutinyIdsOk(driverScrutinyId: d, eventRegistrationId: r),
            isFalse,
            reason: 'driver scrutiny "$d", registration "$r"');
      }
    });
  });

  group('kart driver age (user 2026-11-30: from app_users.dob)', () {
    final today = DateTime(2026, 11, 30);

    test('whole years, birthday counts from that day', () {
      expect(ageOnDate(DateTime(2011, 11, 30), today), 15); // birthday today
      expect(ageOnDate(DateTime(2011, 12, 1), today), 14); // tomorrow
      expect(ageOnDate(DateTime(2011, 11, 29), today), 15);
      expect(ageOnDate(DateTime(2012, 1, 1), today), 14);
      expect(ageOnDate(DateTime(2010, 12, 31), today), 15);
      expect(ageOnDate(null, today), isNull);
      expect(ageOnDate(DateTime(2027, 1, 1), today), isNull); // future dob
    });

    test('29 Feb birthday: 15 on 1 Mar in a non-leap year', () {
      final dob = DateTime(2012, 2, 29);
      expect(ageOnDate(dob, DateTime(2027, 2, 28)), 14);
      expect(ageOnDate(dob, DateTime(2027, 3, 1)), 15);
    });

    test('dob wins over a stale stored age', () {
      // Stored 14 but turned 15 → normal list.
      final age = kartDriverAge(
          dob: DateTime(2011, 6, 1), storedAge: 14, today: today);
      expect(age, 15);
      expect(kartDriverUsesU15Helmet(age), isFalse);
      // Stored 0 with a dob → real age.
      expect(
          kartDriverAge(dob: DateTime(2016, 1, 1), storedAge: 0, today: today),
          10);
    });

    test('no dob → stored age; 0 or null → unknown (normal list)', () {
      expect(kartDriverAge(dob: null, storedAge: 12, today: today), 12);
      expect(kartDriverAge(dob: null, storedAge: 0, today: today), isNull);
      expect(kartDriverAge(dob: null, storedAge: null, today: today), isNull);
      expect(kartDriverUsesU15Helmet(
              kartDriverAge(dob: null, storedAge: 0, today: today)),
          isFalse);
    });
  });

  group('kart age from an app_users row (qa 2026-11-30)', () {
    final today = DateTime(2026, 11, 30);
    int? ageOf(Map<String, dynamic> data) {
      final row = AppUsersRow(data);
      return kartDriverAge(dob: row.dob, storedAge: row.age, today: today);
    }

    String? helmetFor(Map<String, dynamic> data) => kartHelmetStandardToSave(
          age: ageOf(data),
          u15Value: 'SNELL CMS 2016',
          standardValue: 'FIA 8859 - 2015',
        );

    test('date column text parses to the same calendar day (no shift)', () {
      final dob = AppUsersRow({'dob': '2011-11-30'}).dob!;
      expect([dob.year, dob.month, dob.day], [2011, 11, 30]);
      expect(ageOf({'dob': '2011-11-30', 'age': 14}), 15); // birthday today
      expect(ageOf({'dob': '2011-12-01', 'age': 15}), 14); // birthday tomorrow
    });

    test('U15 value written: <15, >=15, unknown', () {
      expect(helmetFor({'dob': '2012-01-01'}), 'SNELL CMS 2016'); // 14
      expect(helmetFor({'dob': '2011-11-30'}), 'FIA 8859 - 2015'); // 15 today
      expect(helmetFor({'dob': null, 'age': 9}), 'SNELL CMS 2016');
      expect(helmetFor({'dob': null, 'age': 0}), 'FIA 8859 - 2015');
      expect(helmetFor({'dob': null, 'age': null}), 'FIA 8859 - 2015');
      expect(helmetFor(<String, dynamic>{}), 'FIA 8859 - 2015');
      // Future dob (bad data) → unknown, stored age not used.
      expect(ageOf({'dob': '2027-05-01', 'age': 10}), isNull);
    });
  });

  group('kart U15 helmet rule (DS8: one age rule, kartDriverAge)', () {
    test('under 15 → U15 list and U15 value', () {
      for (final age in [0, 8, 14]) {
        expect(kartDriverUsesU15Helmet(age), isTrue, reason: 'age $age');
        expect(
            kartHelmetStandardToSave(
                age: age, u15Value: 'SNELL CMS 2016', standardValue: 'X'),
            'SNELL CMS 2016');
      }
    });

    test('15 and older → normal list and normal value', () {
      for (final age in [15, 16, 40]) {
        expect(kartDriverUsesU15Helmet(age), isFalse, reason: 'age $age');
        expect(
            kartHelmetStandardToSave(
                age: age, u15Value: 'U', standardValue: 'FIA 8859 - 2015'),
            'FIA 8859 - 2015');
      }
    });

    test('unknown age → normal list, its (row-seeded) value is kept', () {
      expect(kartDriverUsesU15Helmet(null), isFalse);
      // The U15 value (null: that list was never shown) must not wipe the
      // stored helmet standard.
      expect(
          kartHelmetStandardToSave(
              age: null, u15Value: null, standardValue: 'SNELL K2020'),
          'SNELL K2020');
    });
  });

  group('two-wheeler gear columns (DS14)', () {
    const gear = TwoWheelGearInput(
      helmetStandard: 'ECE 22.06',
      helmetSerialNumber: 'H-1',
      overallsStandard: 'EN 17092',
      overallsSerialNumber: 'O-1',
      bodyProtectionStandard: 'EN 1621-2',
      bodyProtectionSerialNumber: 'P-1',
      glovesStandard: 'EN 13594',
      shoesStandard: 'EN 13634',
    );

    test('each field goes to its own column (exact map)', () {
      expect(twoWheelGearData(gear), {
        'helmet_standard': 'ECE 22.06',
        'helmet_serial_number': 'H-1',
        'overalls_standard': 'EN 17092',
        'overalls_serial_number': 'O-1',
        'gloves_standard': 'EN 13594',
        'shoes_standard': 'EN 13634',
        'body_protection_standard': 'EN 1621-2',
        'body_protection_serial_number': 'P-1',
      });
    });

    test('serials are never the standard text, gloves never the shoes text',
        () {
      final data = twoWheelGearData(gear);
      expect(data['helmet_serial_number'], isNot(data['helmet_standard']));
      expect(data['overalls_serial_number'], isNot(data['overalls_standard']));
      expect(data['body_protection_serial_number'],
          isNot(data['body_protection_standard']));
      expect(data['gloves_standard'], isNot(data['shoes_standard']));
    });
  });

  group('scrutineer result data (Save Approvals)', () {
    final at = DateTime(2026, 11, 29, 10, 30);
    Map<String, dynamic> data({
      String? drawn,
      String? saved = 'https://x/old.png',
      bool? passed,
      bool? helmet,
    }) =>
        driverScrutineerResultData(
          drawnSignature: drawn,
          savedSignature: saved,
          scrutinisedBy: 'Scrutineer A',
          passed: passed,
          scrutinisedAt: at,
          remarks: 'ok',
          helmetChecked: helmet,
          overallsChecked: true,
          glovesChecked: false,
          shoesChecked: null,
          bodyProtChecked: true,
        );

    test('keys and null → false defaults (same as valueOrDefault)', () {
      expect(data(passed: null, helmet: null), {
        'driverSignature': 'https://x/old.png',
        'scrutinised_by': 'Scrutineer A',
        'passed': false,
        'scrutinised_at': at.toUtc().toIso8601String(),
        'remarks': 'ok',
        'isHelmetChecked': false,
        'isOverallsChecked': true,
        'isGlovesChecked': false,
        'isShoesChecked': false,
        'isBodyProtChecked': true,
      });
      expect(data(passed: true)['passed'], isTrue);
    });

    test('scrutinised_at is UTC (DS10)', () {
      final text = data()['scrutinised_at'] as String;
      expect(text, endsWith('Z'));
      expect(DateTime.parse(text), at.toUtc());
    });

    test('signature: drawn in this session wins, else the saved one', () {
      expect(data(drawn: 'https://x/new.png')['driverSignature'],
          'https://x/new.png');
      expect(data(drawn: '')['driverSignature'], 'https://x/old.png');
      expect(data(drawn: null, saved: null)['driverSignature'], isNull);
    });

    test('isScrutineerOK only when kart AND driver are OK', () {
      expect(driverScrutineerOk(kartOK: true, driverOK: true), isTrue);
      expect(driverScrutineerOk(kartOK: true, driverOK: false), isFalse);
      expect(driverScrutineerOk(kartOK: null, driverOK: true), isFalse);
      expect(driverScrutineerOk(), isFalse);
    });
  });

  group('adult missing standards (DS22: one message, same rule)', () {
    test('lists every null standard in the old order', () {
      final missing = adultMissingStandards(
        helmet: null,
        fhr: 'FIA 8858-2010',
        overalls: null,
        balaclava: 'B',
        undergarments: 'U',
        gloves: null,
        shoes: 'S',
        socks: null,
      );
      expect(missing, [
        'Helmet standard',
        'Protective clothing standard',
        'Gloves standard',
        'Socks standard',
      ]);
      expect(missingStandardsMessage(missing),
          'Please select: Helmet standard, Protective clothing standard, '
          'Gloves standard, Socks standard.');
    });

    test('all 8 selected → nothing missing', () {
      expect(
          adultMissingStandards(
            helmet: 'a',
            fhr: 'b',
            overalls: 'c',
            balaclava: 'd',
            undergarments: 'e',
            gloves: 'f',
            shoes: 'g',
            socks: 'h',
          ),
          isEmpty);
    });

    test('all 8 null → all 8 listed', () {
      expect(
          adultMissingStandards(
            helmet: null,
            fhr: null,
            overalls: null,
            balaclava: null,
            undergarments: null,
            gloves: null,
            shoes: null,
            socks: null,
          ).length,
          8);
    });
  });

  group('shared helpers', () {
    test('check date shows minutes, not the month (DS7)', () {
      expect(kScrutinyCheckDateFormat, 'y-MMM-d h:mm a');
    });

    test('dismissed signature sheet keeps the new signature (DS7b)', () {
      expect(signatureAfterSheet('a', null), 'a');
      expect(signatureAfterSheet('a', ''), 'a');
      expect(signatureAfterSheet('a', 'b'), 'b');
    });

    test('Scrutiny OK seeded from the saved row (DS12)', () {
      expect(seedScrutinyOk(null, true), isTrue);
      expect(seedScrutinyOk(false, true), isFalse);
      expect(seedScrutinyOk(null, null), isNull);
    });
  });

  group('form sources use the rules above', () {
    const dir = 'lib/pages/user_pages/02_driver_scruitny_pages/';
    String src(String f) => File('$dir$f').readAsStringSync();
    final adult = src(
        'adult_driver_scrutinycheck/adult_driver_scrutinycheck_widget.dart');
    final kart =
        src('kart_driver_scrutinycheck/kart_driver_scrutinycheck_widget.dart');
    final two = src(
        'two_wheel_driver_scrutinycheck/two_wheel_driver_scrutinycheck_widget.dart');

    test('kart: all 3 saves use the one age rule, no Firestore DOB age', () {
      expect('kartHelmetStandardToSave('.allMatches(kart).length, 3);
      expect(kart.contains('psDriverAge'), isFalse);
      expect(kart.contains('appUserAge'), isFalse);
      // Shown age, helmet list and saves all go through _ageOf (dob-based).
      expect(RegExp(r'\?\.age\b').allMatches(kart).length, 1,
          reason: 'only the stored-age fallback inside _ageOf');
      expect('_ageOf('.allMatches(kart).length, greaterThanOrEqualTo(4));
    });

    test('two-wheeler: all 3 saves write the gear map', () {
      expect('twoWheelGearData(_twoWheelGear())'.allMatches(two).length, 3);
    });

    test('Submit no longer writes created_at (DS11)', () {
      for (final s in [adult, kart, two]) {
        expect(s.contains("'created_at'"), isFalse);
      }
    });

    test('no plain SnackBars / raw AlertDialogs, check date fixed', () {
      for (final s in [adult, kart, two]) {
        expect(s.contains('SnackBar('), isFalse);
        expect(s.contains('AlertDialog('), isFalse);
        expect(s.contains('h:MM'), isFalse);
      }
    });
  });

  group('form pages refuse without ids (no query)', () {
    Future<void> pump(WidgetTester tester, Widget form) async {
      FFAppState.reset();
      await tester.pumpWidget(
        ChangeNotifierProvider<FFAppState>.value(
          value: FFAppState(),
          child: MaterialApp(home: form),
        ),
      );
      await tester.pump();
    }

    testWidgets('adult: missing driver scrutiny id', (tester) async {
      await pump(
          tester,
          const AdultDriverScrutinycheckWidget(
              driverScrutinyID: null, eventRegID: 'r1', pCategory: 'F4'));
      expect(find.text(kDriverScrutinyMissingIdsMessage), findsOneWidget);
      expect(find.text(kDriverScrutinyTitle), findsOneWidget);
      expect(find.text('Save Approvals'), findsNothing);
    });

    testWidgets('kart: empty registration id', (tester) async {
      await pump(
          tester,
          const KartDriverScrutinycheckWidget(
              driverScrutinyID: 'd1', eventRegID: ' ', pCategory: 'Junior'));
      expect(find.text(kDriverScrutinyMissingIdsMessage), findsOneWidget);
      expect(find.text('Submit for Scrutiny'), findsNothing);
    });

    testWidgets('two-wheeler: both ids missing', (tester) async {
      await pump(
          tester,
          const TwoWheelDriverScrutinycheckWidget(
              driverScrutinyID: null, eventRegID: null, pCategory: 'RE'));
      expect(find.text(kDriverScrutinyMissingIdsMessage), findsOneWidget);
      expect(find.text('Save Draft'), findsNothing);
    });
  });

  group('kartHelmetStandardMissing (Submit, user 2026-12-19)', () {
    test('nothing chosen -> missing, for any age', () {
      expect(
          kartHelmetStandardMissing(age: 12, u15Value: null, standardValue: null),
          isTrue);
      expect(
          kartHelmetStandardMissing(age: 20, u15Value: null, standardValue: null),
          isTrue);
      expect(
          kartHelmetStandardMissing(
              age: null, u15Value: null, standardValue: null),
          isTrue);
    });

    test('under 15 checks the U15 choice against the U15 list', () {
      expect(
          kartHelmetStandardMissing(
              age: 12, u15Value: 'SNELL CMR 2016', standardValue: null),
          isFalse);
      // Only the normal choice is set: not what an under-15 driver saves.
      expect(
          kartHelmetStandardMissing(
              age: 12, u15Value: null, standardValue: 'SNELL CMR 2016'),
          isTrue);
      // An adult helmet (e.g. copied from an older entry) is not allowed.
      expect(
          kartHelmetStandardMissing(
              age: 14, u15Value: 'FIA 8860 - 2018', standardValue: null),
          isTrue);
    });

    test('15 and over / unknown age checks the normal list', () {
      expect(
          kartHelmetStandardMissing(
              age: 15, u15Value: null, standardValue: 'FIA 8878 - 2024'),
          isFalse);
      expect(
          kartHelmetStandardMissing(
              age: null, u15Value: null, standardValue: 'SNELL K2020'),
          isFalse);
      expect(
          kartHelmetStandardMissing(
              age: 30, u15Value: 'SNELL CMS 2016', standardValue: 'Other'),
          isTrue);
    });

    test('lists keep their values (U15 list is part of the normal list)', () {
      expect(kKartHelmetU15Options, ['SNELL CMS 2016', 'SNELL CMR 2016']);
      expect(kKartHelmetOptions.length, 13);
      expect(kKartHelmetOptions.first, 'SNELL CMS 2016');
      expect(kKartHelmetOptions.last, 'FIA 8878 - 2024');
      expect(kKartHelmetOptions.toSet().containsAll(kKartHelmetU15Options),
          isTrue);
    });
  });
}
