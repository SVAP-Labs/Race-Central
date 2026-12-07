// MECO entry form (PG 10, 2026-12-05): pins the exact data each page writes
// (same keys and values the pages wrote inline before PG 10), the step titles,
// the lock/submit rules, the stored-phone split and the date-picker cancel.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/flutter_flow_util.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_form_helpers.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_registration/meco_registration_model.dart';

void main() {
  final now = DateTime(2026, 12, 5, 14, 30, 15);

  group('sheet insert', () {
    test('new entry row', () {
      expect(
        mecoNewEntryData(
          driverId: 'drv-1',
          eventId: 'evt-1',
          category: 'Micro Max',
          teamName: 'Team A',
          championshipId: 'ch-1',
          now: now,
        ),
        {
          'driver_id': 'drv-1',
          'event_id': 'evt-1',
          'category': 'Micro Max',
          'registered_at': '2026-12-05T14:30:15.000',
          'teamName': 'Team A',
          'status': 'pending_submission',
          'championship_id': 'ch-1',
        },
      );
    });
  });

  group('page 0 licence', () {
    test('typed licence', () {
      expect(mecoLicenceData('FMSCI123'), {'fmsci_licenseNumber': 'FMSCI123'});
    });
    test('empty licence is stored as "-"', () {
      expect(mecoLicenceData(''), {'fmsci_licenseNumber': '-'});
    });
  });

  group('page 1 numbers', () {
    test('two numbers', () {
      expect(mecoNumbersData(option1: '27', option2: '45'), {
        'entry_number': 27,
        'entry_number_2': '45',
      });
    });
    test('option 2 not chosen ("-") is stored as "0"', () {
      expect(mecoNumbersData(option1: '7', option2: '-'), {
        'entry_number': 7,
        'entry_number_2': '0',
      });
    });
    test('unreadable option 1 is 0', () {
      expect(mecoNumbersData(option1: 'x', option2: '3'), {
        'entry_number': 0,
        'entry_number_2': '3',
      });
    });
    test('Firestore preferred number', () {
      expect(
          mecoPreferredNumberUserData('27'), {'preffered_entry_number': '27'});
    });
  });

  group('page 2 address + emergency', () {
    const input = MecoAddressInput(
      addressLane: '12 Lane',
      streetLane: 'Main St',
      city: 'Chennai',
      state: 'TN',
      pincode: '600001',
      country: 'INDIA',
      emergencyName: 'Parent',
      emergencyPhone: '+91-9876543210',
      relationship: 'Father',
      emergencyEmail: 'p@example.com',
    );

    test('country: OTHERS uses the typed text', () {
      expect(mecoCountry('INDIA', 'Nepal'), 'INDIA');
      expect(mecoCountry('OTHERS', 'Nepal'), 'Nepal');
      expect(mecoCountry(null, 'Nepal'), isNull);
    });
    test('emergency phone format', () {
      expect(mecoEmergencyPhone('+91', '9876543210'), '+91-9876543210');
      expect(mecoEmergencyPhone('', ''), '-');
    });
    test('app_users map', () {
      expect(mecoAddressAppUserData(input), {
        'address_lane_1': '12 Lane',
        'address_lane_2': 'Main St',
        'city': 'Chennai',
        'state': 'TN',
        'zipcode': '600001',
        'country': 'INDIA',
        'emergy_name': 'Parent',
        'emergy_relation': 'Father',
        'emergy_contact': '+91-9876543210',
        'emergy_email': 'p@example.com',
      });
    });
    test('Firestore users map (nested fields, unset fields kept)', () {
      expect(mecoAddressUserData(input), {
        'Address.Address_Lane': '12 Lane',
        'Address.Street_Lane': 'Main St',
        'Address.city': 'Chennai',
        'Address.State': 'TN',
        'Address.pincode': '600001',
        'Address.country': 'INDIA',
        'event_Emegency_Details.emergency_name': 'Parent',
        'event_Emegency_Details.emergency_phone': '+91-9876543210',
        'event_Emegency_Details.relationship': 'Father',
        'event_Emegency_Details.emergency_email': 'p@example.com',
      });
    });
    test('event_registrations applicant city', () {
      expect(mecoApplicantCityData('Chennai'), {'applicant_city': 'Chennai'});
    });
  });

  group('page 3 team', () {
    test('team map', () {
      expect(
        mecoTeamData(
          manager: 'Mgr',
          email: 'team@example.com',
          phone: '999',
          fmsciLicence: 'LIC9',
        ),
        {
          'teamManager': 'Mgr',
          'team_email': 'team@example.com',
          'teamMangerPhone': '999',
          'team_fmsciLicense': 'LIC9',
        },
      );
    });
  });

  group('page 4 entry fee', () {
    final late = DateTime(2026, 12, 20);
    test('amount: early radio before the late-fee date, late radio from it',
        () {
      String? amount(DateTime at, DateTime? lateDate) => mecoEntryFeeAmount(
            lateFeeDate: lateDate,
            now: at,
            earlyFeeValue: '15000',
            lateFeeValue: '18000',
          );
      expect(amount(DateTime(2026, 12, 19), late), '15000');
      expect(amount(DateTime(2026, 12, 20), late), '18000');
      expect(amount(DateTime(2030), null), '15000');
    });
    test('fee map with a date', () {
      expect(
        mecoEntryFeeData(
          paymentMode: 'Bank Transfer',
          paidAt: DateTime(2026, 12, 1),
          reference: 'UTR1',
          amount: '15000',
        ),
        {
          'payment_mode': 'Bank Transfer',
          // B3 option 1 (2026-12-07): picked day -> UTC midnight of that day.
          'paid_at': '2026-12-01T00:00:00.000Z',
          'payment_reference': 'UTR1',
          'payment_amount': '15000',
        },
      );
    });
    test('transaction date: picked, else stored', () {
      final picked = DateTime(2026, 12, 2);
      final stored = DateTime(2026, 11, 2);
      expect(mecoTransactionDate(picked, stored), picked);
      expect(mecoTransactionDate(null, stored), stored);
      expect(mecoTransactionDate(null, null), isNull);
    });
  });

  group('page 5 tyre fee', () {
    test('Save map (typed remarks)', () {
      expect(
        mecoTyreSaveData(
          paymentMode: 'UPI Payment',
          utr: 'UTR2',
          paymentTime: DateTime(2026, 12, 3),
          amount: '8000',
          remarks: 'Hello',
        ),
        {
          'tyre_paymentMode': 'UPI Payment',
          'typre_paymentUTR': 'UTR2',
          'tyre_PaymentTime': '2026-12-03T00:00:00.000Z',
          'tyre_amount': '8000',
          'driverRemarks': 'Hello',
        },
      );
    });
    test('Submit map (typed remarks M10, status submitted, registered_at now)',
        () {
      expect(
        mecoSubmitData(
          paymentMode: 'UPI Payment',
          utr: 'UTR2',
          paymentTime: null,
          amount: '8000',
          remarks: 'Typed now',
          now: now,
        ),
        {
          'tyre_paymentMode': 'UPI Payment',
          'typre_paymentUTR': 'UTR2',
          'tyre_PaymentTime': null,
          'status': 'submitted',
          'registered_at': now.toUtc().toIso8601String(),
          'tyre_amount': '8000',
          'driverRemarks': 'Typed now',
        },
      );
    });
  });

  group('rules', () {
    test('lock: everything except pending_submission (and no row)', () {
      expect(mecoFormLocked('pending_submission'), isFalse);
      for (final s in [null, 'submitted', 'approved', 'rejected', 'x']) {
        expect(mecoFormLocked(s), isTrue, reason: '$s');
      }
    });
    test('Submit only for pending_submission (M1)', () {
      expect(mecoCanSubmit('pending_submission'), isTrue);
      for (final s in [null, 'submitted', 'approved', 'rejected', 'x']) {
        expect(mecoCanSubmit(s), isFalse, reason: '$s');
      }
    });
    test('six step titles', () {
      expect(kMecoFormSteps, hasLength(6));
    });
  });

  group('stored emergency phone (same split as before, M7)', () {
    test('code-number', () {
      final p = mecoStoredPhone('+91-9876543210');
      expect(p.code, '+91');
      expect(p.number, '9876543210');
    });
    test('null / empty: +91 and empty number (before: crash on null)', () {
      for (final s in [null, '']) {
        final p = mecoStoredPhone(s);
        expect(p.code, '+91');
        expect(p.number, '');
      }
    });
    test('no dash: whole value in both (as before)', () {
      final p = mecoStoredPhone('98765');
      expect(p.code, '98765');
      expect(p.number, '98765');
    });
    test('several dashes: first part / last part (as before)', () {
      final p = mecoStoredPhone('+1-684-555');
      expect(p.code, '+1');
      expect(p.number, '555');
    });
  });

  group('registration row load (QA 2026-12-05)', () {
    test('first load ok / empty / failed', () {
      var r = mecoRowAfterLoad<String>(previous: null, loaded: ['row']);
      expect(r.rows, ['row']);
      expect(r.outcome, MecoRowLoad.ok);
      r = mecoRowAfterLoad<String>(previous: null, loaded: []);
      expect(r.rows, isEmpty);
      expect(r.outcome, MecoRowLoad.ok, reason: 'no entry: as before');
      r = mecoRowAfterLoad<String>(previous: null, loaded: null);
      expect(r.rows, isEmpty);
      expect(r.outcome, MecoRowLoad.firstLoadFailed);
    });
    test('re-read after a save: new row replaces the old one', () {
      final r = mecoRowAfterLoad<String>(previous: ['old'], loaded: ['new']);
      expect(r.rows, ['new']);
      expect(r.outcome, MecoRowLoad.ok);
    });
    test('re-read failed or empty: last row kept + message', () {
      for (final loaded in [null, <String>[]]) {
        final r = mecoRowAfterLoad<String>(previous: ['old'], loaded: loaded);
        expect(r.rows, ['old']);
        expect(r.outcome, MecoRowLoad.refreshFailed);
      }
    });
  });

  group('date picker cancel keeps the date (M5)', () {
    test('cancel keeps the current date', () {
      final current = DateTime(2026, 12, 1);
      expect(mecoDateAfterPicker(picked: null, current: current), current);
      expect(mecoDateAfterPicker(picked: null, current: null), isNull);
    });
    test('picked: date only', () {
      expect(
        mecoDateAfterPicker(
            picked: DateTime(2026, 12, 4, 10, 5), current: null),
        DateTime(2026, 12, 4),
      );
    });
  });
  group('free fee passes the payment step (M9)', () {
    final lateDate = DateTime(2026, 12, 20);
    final before = DateTime(2026, 12, 19);
    final after = DateTime(2026, 12, 21);

    test('zero means a numeric zero', () {
      for (final f in ['0', '0.00', ' 0 ', '00']) {
        expect(mecoFeeIsFree(f), isTrue, reason: f);
      }
      for (final f in [null, '', '-', 'free', '15000', '0.5']) {
        expect(mecoFeeIsFree(f), isFalse, reason: '$f');
      }
    });

    test('entry fee: the fee shown for the period (late from the late date)',
        () {
      String? free(String? entry, String? late, DateTime at) =>
          mecoFreeEntryFee(
            hasCategoryRow: true,
            entryFee: entry,
            lateEntryFee: late,
            lateFeeDate: lateDate,
            now: at,
          );
      expect(free('0', '5000', before), '0');
      expect(free('0', '5000', after), isNull, reason: 'late fee to pay');
      expect(free('15000', '0', after), '0');
      expect(free('15000', '0', before), isNull);
      expect(free('0', null, after), '0', reason: 'no late fee = entry fee');
      expect(free('', '', before), '0', reason: 'empty fee shown as 0');
      expect(free('15000', '18000', after), isNull);
      expect(free('0.00', null, before), '0.00', reason: 'saved as shown');
    });

    test('no category row (loading / not found): payment stays required', () {
      expect(
        mecoFreeEntryFee(
          hasCategoryRow: false,
          entryFee: null,
          lateEntryFee: null,
          lateFeeDate: null,
          now: before,
        ),
        isNull,
      );
      expect(mecoFreeTyreFee(hasCategoryRow: false, tyreFee: null), isNull);
    });

    test('tyre fee', () {
      expect(mecoFreeTyreFee(hasCategoryRow: true, tyreFee: '0'), '0');
      expect(mecoFreeTyreFee(hasCategoryRow: true, tyreFee: null), '0');
      expect(mecoFreeTyreFee(hasCategoryRow: true, tyreFee: '8000'), isNull);
    });

    test('free entry fee write: same keys, amount = the fee, payment fields '
        'as they are', () {
      expect(
        mecoEntryFeeData(
          paymentMode: '-',
          paidAt: null,
          reference: '',
          amount: '0',
        ),
        {
          'payment_mode': '-',
          'paid_at': null,
          'payment_reference': '',
          'payment_amount': '0',
        },
      );
    });
  });

  group('racing number message (M18)', () {
    test('Option 1 chosen: no message', () {
      expect(
        mecoNumberChoiceMessage(
            option1: '7', available: const [], numbersLoading: false),
        isNull,
      );
    });
    test('Option 1 empty: pick / none available / still loading', () {
      expect(
        mecoNumberChoiceMessage(
            option1: null, available: const ['7'], numbersLoading: false),
        kMecoPickNumberMessage,
      );
      expect(
        mecoNumberChoiceMessage(
            option1: null, available: const [], numbersLoading: false),
        kMecoNoNumbersMessage,
      );
      expect(
        mecoNumberChoiceMessage(
            option1: null, available: const [], numbersLoading: true),
        kMecoNumbersLoadingMessage,
      );
    });
  });

  group('"- For 2 Set Tyres" (MD6)', () {
    test('JuniorMAX / SeniorMAX in any case', () {
      for (final c in [
        'JuniorMAX',
        'SeniorMAX',
        'SeniorMax',
        'juniormax',
        'SENIORMAX',
      ]) {
        expect(mecoShowsTwoTyreSets(c), isTrue, reason: c);
      }
    });
    test('no other names', () {
      for (final c in [
        null,
        '',
        'MicroMAX',
        'MiniMAX',
        'Senior MAX',
        'SeniorMAX ',
        'DD2',
        'Rotax Senior',
      ]) {
        expect(mecoShowsTwoTyreSets(c), isFalse, reason: '$c');
      }
    });
  });

  group('case normalisation on every platform (M20)', () {
    // The web formatter re-cases the whole text on every keystroke; saving
    // once must give the same text (Android/iOS now store what web stores).
    String webTyped(String raw, TextCapitalization mode) {
      var text = '';
      for (final ch in raw.split('')) {
        text = (text + ch).toCapitalization(mode);
      }
      return text;
    }

    test('same mode as each web formatter', () {
      expect(kMecoTextFieldCase, hasLength(MecoTextField.values.length));
      const words = [
        MecoTextField.addressLane,
        MecoTextField.streetLane,
        MecoTextField.entrantManager,
      ];
      for (final f in MecoTextField.values) {
        final expected = f == MecoTextField.remarks
            ? TextCapitalization.sentences
            : words.contains(f)
                ? TextCapitalization.words
                : TextCapitalization.characters;
        expect(kMecoTextFieldCase[f], expected, reason: '$f');
      }
    });

    test('save-time result equals the web as-you-type result', () {
      const samples = [
        'mg road 12',
        'chennai',
        'abc-123 xy',
        'please note: two karts',
        '',
      ];
      for (final mode in kMecoTextFieldCase.values.toSet()) {
        for (final raw in samples) {
          expect(raw.toCapitalization(mode), webTyped(raw, mode),
              reason: '$mode "$raw"');
        }
      }
    });

    test('model normalises every cased field before a save', () {
      final m = MecoRegistrationModel();
      TextEditingController c(String t) => TextEditingController(text: t);
      m.fmsciLicenseTextController = c('tn-123');
      m.addressLaneTextController = c('mg road');
      m.streetLaneTextController = c('2nd street');
      m.cityTextTextController = c('chennai');
      m.stateTextFieldTextController = c('tamil nadu');
      m.countryTextFieldTextController = c('nepal');
      m.emergencyTextFieldTextController = c('ravi');
      m.relationshipTextFieldTextController = c('father');
      m.entrantManagerTextController = c('team lead');
      m.entrantFmsciTextController = c('ab12');
      m.feeUTRTextFieldTextController = c('utr9x');
      m.textController18 = c('tyre7k');
      m.textController19 = c('two sets please');
      m.zipcodeTextFieldTextController = c('600001');
      m.entrantemailTextController = c('Team@Mail.com');
      m.normalizeTextCase();
      expect(m.fmsciLicenseTextController!.text, 'TN-123');
      expect(m.addressLaneTextController!.text, 'Mg Road');
      expect(m.streetLaneTextController!.text, '2nd Street');
      expect(m.cityTextTextController!.text, 'CHENNAI');
      expect(m.stateTextFieldTextController!.text, 'TAMIL NADU');
      expect(m.countryTextFieldTextController!.text, 'NEPAL');
      expect(m.emergencyTextFieldTextController!.text, 'RAVI');
      expect(m.relationshipTextFieldTextController!.text, 'FATHER');
      expect(m.entrantManagerTextController!.text, 'Team Lead');
      expect(m.entrantFmsciTextController!.text, 'AB12');
      expect(m.feeUTRTextFieldTextController!.text, 'UTR9X');
      expect(m.textController18!.text, 'TYRE7K');
      expect(m.textController19!.text, 'Two sets please');
      // Fields without a case formatter are left alone.
      expect(m.zipcodeTextFieldTextController!.text, '600001');
      expect(m.entrantemailTextController!.text, 'Team@Mail.com');
    });

    test('missing controllers are skipped', () {
      expect(() => MecoRegistrationModel().normalizeTextCase(), returnsNormally);
    });
  });
}
