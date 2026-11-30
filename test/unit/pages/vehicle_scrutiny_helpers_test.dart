// PG 8b (2026-11-29): JK vehicle scrutiny forms (touring, F4, one-make 4W,
// two-wheeler) + hub launcher. Pure rules only — no Supabase / Firebase.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_helpers.dart';
import 'package:race_central/pages/user_pages/01_vehicle_scrutiny_pages/vehicle_scrutiny_helpers.dart';

void main() {
  group('vehicleScrutinyIdsOk (V1: no unfiltered load/save)', () {
    test('both ids set → ok', () {
      expect(
          vehicleScrutinyIdsOk(
              kartScrutinyId: 'k1', eventRegistrationId: 'r1'),
          isTrue);
    });

    test('a null / empty / blank id → refused', () {
      for (final (k, r) in [
        (null, 'r1'),
        ('k1', null),
        ('', 'r1'),
        ('k1', ''),
        ('  ', 'r1'),
        ('k1', ' '),
        (null, null),
      ]) {
        expect(
            vehicleScrutinyIdsOk(kartScrutinyId: k, eventRegistrationId: r),
            isFalse,
            reason: 'kart "$k", registration "$r"');
      }
    });

    test('hasMatchId (driver signature lookup) skips null / empty', () {
      expect(hasMatchId(null), isFalse);
      expect(hasMatchId(''), isFalse);
      expect(hasMatchId('d1'), isTrue);
    });
  });

  group('seedScrutinyOk (V8)', () {
    test('no value yet → saved passed', () {
      expect(seedScrutinyOk(null, true), isTrue);
      expect(seedScrutinyOk(null, false), isFalse);
      expect(seedScrutinyOk(null, null), isNull);
    });

    test('existing value (user toggled / already seeded) is kept', () {
      expect(seedScrutinyOk(false, true), isFalse);
      expect(seedScrutinyOk(true, false), isTrue);
    });
  });

  group('allowed-car prefill (V4)', () {
    final body = [
      {'homologation_nameno': 'LGB F4', 'cc': 1300, 'min_weight': '535 Kg'},
      {'homologation_nameno': 'OTHER', 'cc': 999, 'min_weight': '1 Kg'},
    ];

    test('reads the first row; numbers as text', () {
      expect(allowedCarField(body, 'homologation_nameno'), 'LGB F4');
      expect(allowedCarField(body, 'cc'), '1300');
      expect(allowedCarField(body, 'min_weight'), '535 Kg');
    });

    test('no row / bad body / missing or null value → null, never "null"', () {
      expect(allowedCarField(const [], 'cc'), isNull);
      expect(allowedCarField(null, 'cc'), isNull);
      expect(allowedCarField({'message': 'error'}, 'cc'), isNull);
      expect(allowedCarField(const ['x'], 'cc'), isNull);
      expect(allowedCarField([{'cc': null}], 'cc'), isNull);
      expect(allowedCarField([{'cc': 'null'}], 'cc'), isNull);
      expect(allowedCarField([{'cc': '  '}], 'cc'), isNull);
      expect(allowedCarField([{'other': 1}], 'cc'), isNull);
    });

    test('fills only an empty field', () {
      expect(prefillIfEmpty('', '1300'), '1300');
      expect(prefillIfEmpty(null, '1300'), '1300');
      expect(prefillIfEmpty('  ', '1300'), '1300');
      // A literal "null" saved by the old prefill counts as empty.
      expect(prefillIfEmpty('null', '1300'), '1300');
    });

    test('never overwrites a saved value', () {
      expect(prefillIfEmpty('1598', '1300'), isNull);
      expect(prefillIfEmpty('LGB F4', 'OTHER'), isNull);
    });

    test('no RPC value → field left alone', () {
      expect(prefillIfEmpty('', null), isNull);
      expect(prefillIfEmpty('', ''), isNull);
      expect(prefillIfEmpty('1598', null), isNull);
    });
  });

  group('signatureAfterSheet (dismissed sheet keeps the new signature)', () {
    test('new URL replaces', () {
      expect(signatureAfterSheet('a', 'b'), 'b');
      expect(signatureAfterSheet(null, 'b'), 'b');
    });

    test('dismissed (null / empty / not a string) keeps current', () {
      expect(signatureAfterSheet('a', null), 'a');
      expect(signatureAfterSheet('a', ''), 'a');
      expect(signatureAfterSheet('a', 3), 'a');
      expect(signatureAfterSheet(null, null), isNull);
    });
  });

  test('check date format uses minutes (mm), not month (MM)', () {
    expect(kScrutinyCheckDateFormat, 'y-MMM-d h:mm a');
  });

  group('form sources (PG 8b)', () {
    const dir = 'lib/pages/user_pages/01_vehicle_scrutiny_pages';
    const forms = [
      '$dir/touring_vehicle_scrutiny/touring_vehicle_scrutiny_widget.dart',
      '$dir/open_wheel_vehicle_scrutiny/open_wheel_vehicle_scrutiny_widget.dart',
      '$dir/onemake4_w_scrutiny_form/onemake4_w_scrutiny_form_widget.dart',
      '$dir/two_wheeler_scrutiny/two_wheeler_scrutiny_widget.dart',
    ];

    test('each form: id guard, UTC scrutinised_at, no raw SnackBar / dead code',
        () {
      for (final path in forms) {
        final src = File(path).readAsStringSync();
        expect(src, contains('if (!_idsOk)'), reason: path);
        expect(src, contains('getCurrentTimestamp.toUtc()'), reason: path);
        expect(src, isNot(contains('SnackBar(')), reason: path);
        expect(src, isNot(contains('AlertDialog(')), reason: path);
        expect(src, isNot(contains('if (false)')), reason: path);
        expect(src, isNot(contains('h:MM a')), reason: path);
        expect(src, contains('seedScrutinyOk('), reason: path);
        expect(src, contains('signatureAfterSheet('), reason: path);
      }
    });

    test('2W submit no longer writes spare_engine_number (V6)', () {
      final src = File(forms[3]).readAsStringSync();
      expect(src, isNot(contains("'spare_engine_number'")));
    });

    test('F4 + 1M4W: no fixed delay, prefill only when empty (V4)', () {
      for (final path in [forms[1], forms[2]]) {
        final src = File(path).readAsStringSync();
        expect(src, isNot(contains('Future.delayed')), reason: path);
        expect(src, contains('prefillIfEmpty('), reason: path);
        expect(src, isNot(contains(r"$[0].cc")), reason: path);
      }
    });
  });

  group('vehicleScrutinyRouteParams (hub, V1)', () {
    Map<String, String?> params(VehicleScrutinyForm form) =>
        vehicleScrutinyRouteParams(
          form,
          kartScrutinyID: 'k1',
          eventRegistrationID: 'r1',
          category: 'Cat',
          driverScrutinyID: 'd1',
          isTurboAllowed: 'true',
        );

    test('one-make 4W now gets driverScrutinyID (+ turbo)', () {
      expect(params(VehicleScrutinyForm.onemake4w), {
        'kartScrutinyID': 'k1',
        'eventRegistrationID': 'r1',
        'category': 'Cat',
        'driverScrutinyID': 'd1',
        'isTurboAllowed': 'true',
      });
    });

    test('other forms get the same parameters as before', () {
      expect(params(VehicleScrutinyForm.touring), {
        'kartScrutinyID': 'k1',
        'eventRegistrationID': 'r1',
        'category': 'Cat',
        'driverScrutinyID': 'd1',
        'isTurboAllowed': 'true',
      });
      for (final form in [
        VehicleScrutinyForm.kart,
        VehicleScrutinyForm.openWheel,
        VehicleScrutinyForm.twoWheeler,
      ]) {
        expect(
            params(form),
            {
              'kartScrutinyID': 'k1',
              'eventRegistrationID': 'r1',
              'category': 'Cat',
              'driverScrutinyID': 'd1',
            },
            reason: '$form');
      }
    });

    test('every form gets a driverScrutinyID key', () {
      for (final form in VehicleScrutinyForm.values) {
        expect(params(form).containsKey('driverScrutinyID'), isTrue,
            reason: '$form');
      }
    });
  });
}
