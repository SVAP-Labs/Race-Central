// IAME entry form model (PG page 4, step 1, 2026-11-28):
// normalizeTextCase() and totalPayable(). No backend: rows are in-memory.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/supabase/supabase.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_registration/iame_registration_model.dart';

void main() {
  group('IameRegistrationModel.normalizeTextCase', () {
    test('null controllers (pages not built yet) are skipped, no throw', () {
      final model = IameRegistrationModel();
      expect(model.normalizeTextCase, returnsNormally);
      expect(model.fmsciLicenseTextController, isNull);
    });

    test('characters fields are upper-cased, words fields title-cased', () {
      final model = IameRegistrationModel()
        ..fmsciLicenseTextController = TextEditingController(text: 'ab-12x')
        ..addressLaneTextController =
            TextEditingController(text: '12 gandhi road')
        ..streetLaneTextController = TextEditingController(text: 'near park')
        ..cityTextTextController = TextEditingController(text: 'chennai')
        ..stateTextFieldTextController =
            TextEditingController(text: 'tamil nadu')
        ..countryTextFieldTextController = TextEditingController(text: 'india')
        ..emergencyTextFieldTextController =
            TextEditingController(text: 'ravi kumar')
        ..relationshipTextFieldTextController =
            TextEditingController(text: 'father')
        ..entrantManagerTextController =
            TextEditingController(text: 'john mcdonald')
        ..entrantFmsciTextController = TextEditingController(text: 'en123')
        ..paymentRefernceTextController =
            TextEditingController(text: 'utr9x');

      model.normalizeTextCase();

      expect(model.fmsciLicenseTextController!.text, 'AB-12X');
      expect(model.addressLaneTextController!.text, '12 Gandhi Road');
      expect(model.streetLaneTextController!.text, 'Near Park');
      expect(model.cityTextTextController!.text, 'CHENNAI');
      expect(model.stateTextFieldTextController!.text, 'TAMIL NADU');
      expect(model.countryTextFieldTextController!.text, 'INDIA');
      expect(model.emergencyTextFieldTextController!.text, 'RAVI KUMAR');
      expect(model.relationshipTextFieldTextController!.text, 'FATHER');
      // words: only the first letter is raised, the rest is kept as typed.
      expect(model.entrantManagerTextController!.text, 'John Mcdonald');
      expect(model.entrantFmsciTextController!.text, 'EN123');
      expect(model.paymentRefernceTextController!.text, 'UTR9X');
    });

    test('fields without a case rule are untouched (phone, email, zip)', () {
      final model = IameRegistrationModel()
        ..zipcodeTextFieldTextController = TextEditingController(text: '600001')
        ..textController10 = TextEditingController(text: '+91')
        ..emergencycontactTextFieldTextController1 =
            TextEditingController(text: '9876543210')
        ..entrantemailTextController =
            TextEditingController(text: 'Team@Example.com');
      model.normalizeTextCase();
      expect(model.zipcodeTextFieldTextController!.text, '600001');
      expect(model.textController10!.text, '+91');
      expect(model.emergencycontactTextFieldTextController1!.text,
          '9876543210');
      expect(model.entrantemailTextController!.text, 'Team@Example.com');
    });

    test('already-normalised text: no write, no listener, selection kept', () {
      final controller = TextEditingController(text: 'CHENNAI')
        ..selection = const TextSelection.collapsed(offset: 3);
      var notified = 0;
      controller.addListener(() => notified++);
      final model = IameRegistrationModel()..cityTextTextController = controller;
      model.normalizeTextCase();
      model.normalizeTextCase();
      expect(notified, 0);
      expect(controller.selection, const TextSelection.collapsed(offset: 3));
    });

    test('idempotent; empty and double-space text are safe', () {
      final model = IameRegistrationModel()
        ..addressLaneTextController = TextEditingController(text: 'a  b ')
        ..cityTextTextController = TextEditingController(text: '');
      model.normalizeTextCase();
      expect(model.addressLaneTextController!.text, 'A  B ');
      expect(model.cityTextTextController!.text, '');
      model.normalizeTextCase();
      expect(model.addressLaneTextController!.text, 'A  B ');
    });
  });

  group('IameRegistrationModel.totalPayable', () {
    EventCategoriesRow row() => EventCategoriesRow({
          'entry_fee': '17,700',
          'late_entry_fee': '26,550',
          'tyre_fee': '10,000',
          'fuel_fee': '1,500',
        });

    test('fee row not loaded yet -> 0 (Save/Submit then omit payment_amount)',
        () {
      expect(IameRegistrationModel().totalPayable(null), 0);
      expect(IameRegistrationModel().totalPayable(DateTime(2000)), 0);
    });

    test('before the late-fee date: entry + tyre + fuel', () {
      final model = IameRegistrationModel()..feeRow = row();
      expect(model.totalPayable(DateTime(2999)), 29200);
    });

    test('late-fee date passed: late entry + tyre + fuel', () {
      final model = IameRegistrationModel()..feeRow = row();
      expect(model.totalPayable(DateTime(2000)), 38050);
    });

    test('no late-fee date: entry fee (old code threw on lateFeeDate!)', () {
      final model = IameRegistrationModel()..feeRow = row();
      expect(model.totalPayable(null), 29200);
    });

    test('missing fee columns count as 0 (old code threw on fee!)', () {
      final model = IameRegistrationModel()
        ..feeRow = EventCategoriesRow({'entry_fee': '17700'});
      expect(model.totalPayable(null), 17700);
    });
  });
}
