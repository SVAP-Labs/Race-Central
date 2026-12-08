// MECO entry form, form feedback (2026-12-09): which field a refused save
// points at, the validator re-run that picks the first failing field, and
// source pins (tick only after the page 6 "Save" success message; every
// refusal keeps its message and adds a reveal; M9 free-fee paths untouched).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_form_feedback.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_form_helpers.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_registration/meco_registration_model.dart';

const _form =
    'lib/pages/user_pages/meco_pages/meco_registration/meco_registration_widget.dart';

String _read(String p) => File(p).readAsStringSync().replaceAll('\r\n', '\n');

int _count(String src, String needle) => needle.allMatches(src).length;

/// Source of the `onPressed` handler that contains [marker] (from the
/// preceding `onPressed:` to the button's `text:`).
String _handler(String src, String marker, {int from = 0}) {
  final at = src.indexOf(marker, from);
  expect(at, greaterThanOrEqualTo(0), reason: marker);
  final start = src.lastIndexOf('onPressed:', at);
  final end = src.indexOf(RegExp(r'\btext: '), at);
  return src.substring(start, end);
}

void main() {
  group('entry fee (page 5) missing fields', () {
    test('mode first, then amount (form order)', () {
      expect(
        mecoEntryFeeMissing(
            paymentMode: '-', earlyFeeValue: null, lateFeeValue: null),
        [MecoFeeField.mode, MecoFeeField.amount],
      );
      expect(
        mecoEntryFeeMissing(
            paymentMode: '', earlyFeeValue: '1500', lateFeeValue: null),
        [MecoFeeField.mode],
      );
      expect(
        mecoEntryFeeMissing(
            paymentMode: 'UPI Payment', earlyFeeValue: '0', lateFeeValue: ''),
        [MecoFeeField.amount],
      );
    });

    test('same "chosen" rule as the button (late OR early, not 0)', () {
      expect(
        mecoEntryFeeMissing(
            paymentMode: 'Bank Transfer',
            earlyFeeValue: null,
            lateFeeValue: '2000'),
        isEmpty,
      );
      expect(
        mecoEntryFeeMissing(
            paymentMode: null, earlyFeeValue: '1500', lateFeeValue: '0'),
        [MecoFeeField.mode],
      );
    });
  });

  group('tyre fee (page 6) missing fields', () {
    test('amount, mode, date in form order', () {
      expect(
        mecoTyreFeeMissing(amount: '-', paymentMode: '-', hasDate: false),
        [MecoFeeField.amount, MecoFeeField.mode, MecoFeeField.date],
      );
      expect(
        mecoTyreFeeMissing(amount: '4000', paymentMode: null, hasDate: true),
        [MecoFeeField.mode],
      );
      expect(
        mecoTyreFeeMissing(
            amount: '4000', paymentMode: 'UPI Payment', hasDate: false),
        [MecoFeeField.date],
      );
      expect(
        mecoTyreFeeMissing(amount: '', paymentMode: 'UPI Payment', hasDate: true),
        [MecoFeeField.amount],
      );
      expect(
        mecoTyreFeeMissing(
            amount: '4000', paymentMode: 'Bank Transfer', hasDate: true),
        isEmpty,
      );
    });
  });

  test('number message target: Option 1 only for "pick a number"', () {
    expect(mecoNumberMessageTargetsOption1(kMecoPickNumberMessage), isTrue);
    expect(mecoNumberMessageTargetsOption1(kMecoNoNumbersMessage), isFalse);
    expect(mecoNumberMessageTargetsOption1(kMecoNumbersLoadingMessage), isFalse);
  });

  group('model: first failing field (validators re-run, unchanged)', () {
    testWidgets('address page: failing fields in form order', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }));
      final m = MecoRegistrationModel()..initState(ctx);
      addTearDown(m.dispose);
      m.addressLaneTextController = TextEditingController(text: '12 Lane');
      m.streetLaneTextController = TextEditingController(text: 'Main St');
      m.cityTextTextController = TextEditingController();
      m.stateTextFieldTextController = TextEditingController(text: 'TN');
      m.zipcodeTextFieldTextController = TextEditingController(text: '600001');
      m.emergencyTextFieldTextController = TextEditingController(text: 'A');
      m.relationshipTextFieldTextController = TextEditingController(text: 'F');
      m.textController10 = TextEditingController(text: '+91');
      m.emergencycontactTextFieldTextController1 =
          TextEditingController(text: '9000000000');
      m.emergencycontactTextFieldTextController2 =
          TextEditingController(text: 'not-an-email');

      expect(m.failingFieldTargets(ctx, 2),
          [m.cityShakeKey, m.emergencyEmailShakeKey]);

      m.cityTextTextController!.text = 'CHENNAI';
      m.emergencycontactTextFieldTextController2!.text = 'a@b.co';
      expect(m.failingFieldTargets(ctx, 2), isEmpty);
    });

    testWidgets('licence, entrant and UTR pages', (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }));
      final m = MecoRegistrationModel()..initState(ctx);
      addTearDown(m.dispose);
      // Not built yet (null controller) = empty value, as the validator sees.
      expect(m.failingFieldTargets(ctx, 0), [m.fmsciLicenseShakeKey]);
      m.fmsciLicenseTextController = TextEditingController(text: 'AB');
      expect(m.failingFieldTargets(ctx, 0), [m.fmsciLicenseShakeKey],
          reason: 'min 3 characters');
      m.fmsciLicenseTextController!.text = 'ABC123';
      expect(m.failingFieldTargets(ctx, 0), isEmpty);

      expect(m.failingFieldTargets(ctx, 3), [
        m.entrantManagerShakeKey,
        m.entrantMobileShakeKey,
        m.entrantEmailShakeKey,
        m.entrantFmsciShakeKey,
      ]);
      expect(m.failingFieldTargets(ctx, 4), [m.feeUtrShakeKey]);
      expect(m.failingFieldTargets(ctx, 5), [m.tyreUtrShakeKey]);
      expect(m.failingFieldTargets(ctx, 1), isEmpty,
          reason: 'numbers page has no validated text field');
    });
  });

  group('source pins', () {
    final form = _read(_form);

    test('every shake target is wrapped exactly once', () {
      const keys = [
        'fmsciLicenseShakeKey', 'numbersSectionShakeKey', 'no1DropDownShakeKey',
        'addressLaneShakeKey', 'streetLaneShakeKey', 'cityShakeKey',
        'stateShakeKey', 'zipcodeShakeKey', 'emergencyNameShakeKey',
        'relationshipShakeKey', 'emergencyCodeShakeKey',
        'emergencyPhoneShakeKey', 'emergencyEmailShakeKey',
        'entrantManagerShakeKey', 'entrantMobileShakeKey',
        'entrantEmailShakeKey', 'entrantFmsciShakeKey', 'feePayModeShakeKey',
        'feeDateShakeKey', 'entryFeeAmountShakeKey', 'feeUtrShakeKey',
        'tyreFeeAmountShakeKey', 'tyrePayModeShakeKey', 'tyreDateShakeKey',
        'tyreUtrShakeKey',
      ];
      for (final k in keys) {
        expect(_count(form, 'AppShakeTarget(key: _model.$k,'), 1, reason: k);
      }
      expect(_count(form, 'AppShakeTarget(key:'), keys.length);
    });

    test('tick only on page 6 Save, after the "Saved." success message', () {
      expect(_count(form, '_model.saveTick.show();'), 1);
      expect(_count(form, 'successTick: _model.saveTick,'), 1);
      final save = _handler(form, "'Saved.',");
      final message = save.indexOf("'Saved.',");
      final tick = save.indexOf('_model.saveTick.show();');
      expect(tick, greaterThan(message));
      expect(save.indexOf('if (!saved || !context.mounted)'),
          lessThan(message));
      // Nothing between the success message and the tick but its closing.
      expect(
          save
              .substring(message, tick)
              .replaceAll(RegExp(r'\s+'), ''),
          "'Saved.',type:AppMessageType.success,);");
      // Submit (navigates away) has no tick.
      final submitStart = form.indexOf('} else if (mecoCanSubmit(');
      final submit =
          form.substring(submitStart, form.indexOf("text: 'Submit'", submitStart));
      expect(submit.contains('mecoSubmitData('), isTrue);
      expect(submit.contains('saveTick'), isFalse);
      expect(submit.contains('successTick'), isFalse);
    });

    test('validate refusals reveal the failing field, then return', () {
      for (final page in [0, 2, 3, 4, 5]) {
        expect(
            RegExp('\\.validate\\(\\)\\)?\\) \\{\\s*(safeSetState\\(\\(\\) => _model\\s*\\.aOVValidate = false\\);\\s*)?_revealInvalidFields\\($page\\);\\s*return;')
                .hasMatch(form),
            isTrue,
            reason: 'page $page');
      }
      expect(_count(form, '_revealInvalidFields(5);'), 2, reason: 'Save+Submit');
    });

    test('message refusals keep the message and add a reveal', () {
      String after(String message) {
        final at = form.indexOf(message);
        expect(at, greaterThanOrEqualTo(0), reason: message);
        return form.substring(at, at + 400);
      }

      expect(after('numberMessage);').contains('_revealTargets(['), isTrue);
      expect(after("'Please select the payment mode.');")
          .contains('_model.feePayModeShakeKey'), isTrue);
      expect(after("'Please choose the payment mode and the amount paid.');")
          .contains('mecoEntryFeeMissing('), isTrue);
      expect(after("'Please select the fee transaction date.');")
          .contains('_model.feeDateShakeKey'), isTrue);
      expect(
          after("'Please choose the payment amount, mode and transaction date.');")
              .contains('_revealTyreFeeProblems();'),
          isTrue);
      expect(after("'Please choose the payment mode and the transaction date.');")
          .contains('_revealTyreFeeProblems();'), isTrue);
      expect(
          RegExp(r'_model\.tyrePaymentModeValue ==\s*null\) \{\s*_revealTargets\(\[\s*_model\.tyrePayModeShakeKey\s*\]\);\s*return;')
              .allMatches(form)
              .length,
          2);
    });

    test('system errors (missing id, save failed) never shake', () {
      final canWrite = form.indexOf('bool _canWrite(');
      final saveEnd = form.indexOf('/// Form feedback (2026-12-09)');
      expect(saveEnd, greaterThan(canWrite));
      final guards = form.substring(canWrite, saveEnd);
      expect(guards.contains('reveal'), isFalse);
      expect(guards.contains('shake'), isFalse);
    });

    test('reveals are never awaited', () {
      expect(form.contains('await revealFirstProblem'), isFalse);
      expect(form.contains('await revealProblems'), isFalse);
      expect(form.contains('await _reveal'), isFalse);
    });
  });
}
