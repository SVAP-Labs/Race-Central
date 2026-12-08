// IAME entry form feedback (form feedback wiring, 2026-12-09): which field is
// revealed on a refused save, and source pins that the tick / shakes sit at
// the right places without changing the existing refusals. No backend.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/app_form_feedback.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_form_helpers.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_registration/iame_registration_model.dart';

const _widgetPath = 'lib/pages/user_pages/iame_pages/iame_registration/'
    'iame_registration_widget.dart';
const _sheetPath = 'lib/pages/user_pages/iame_pages/iame_event_registration/'
    'iame_event_registration_widget.dart';

String _read(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

/// Source with all whitespace removed (layout-independent matching).
String _flat(String path) => _read(path).replaceAll(RegExp(r'\s+'), '');

void main() {
  group('iameFirstMissingPaymentInput', () {
    test('mode missing first: null, empty and the "-" placeholder', () {
      for (final mode in [null, '', '-']) {
        expect(
          iameFirstMissingPaymentInput(mode: mode, hasDate: false),
          IamePaymentInput.mode,
        );
        expect(
          iameFirstMissingPaymentInput(
              mode: mode, hasDate: true, checkDeclaration: true),
          IamePaymentInput.mode,
        );
      }
    });

    test('mode set, no date -> date', () {
      expect(
        iameFirstMissingPaymentInput(mode: 'UPI Payment', hasDate: false),
        IamePaymentInput.date,
      );
    });

    test('Save ignores the declaration; Submit checks it last', () {
      expect(
        iameFirstMissingPaymentInput(
            mode: 'Bank Transfer', hasDate: true, declared: false),
        isNull,
      );
      expect(
        iameFirstMissingPaymentInput(
            mode: 'Bank Transfer',
            hasDate: true,
            declared: false,
            checkDeclaration: true),
        IamePaymentInput.declaration,
      );
      expect(
        iameFirstMissingPaymentInput(
            mode: 'Bank Transfer',
            hasDate: true,
            declared: null,
            checkDeclaration: true),
        IamePaymentInput.declaration,
      );
      expect(
        iameFirstMissingPaymentInput(
            mode: 'Bank Transfer',
            hasDate: true,
            declared: true,
            checkDeclaration: true),
        isNull,
      );
    });
  });

  group('IameRegistrationModel validated fields', () {
    testWidgets('failing keys follow the validators, in form order',
        (tester) async {
      late BuildContext ctx;
      await tester.pumpWidget(Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }));
      final model = IameRegistrationModel()..initState(ctx);
      addTearDown(model.dispose);

      model
        ..addressLaneTextController = TextEditingController(text: '12 Road')
        ..streetLaneTextController = TextEditingController(text: '')
        ..cityTextTextController = TextEditingController(text: 'CITY')
        ..stateTextFieldTextController = TextEditingController(text: '')
        ..zipcodeTextFieldTextController = TextEditingController(text: '1')
        ..countryTextFieldTextController = TextEditingController(text: '')
        ..emergencyTextFieldTextController = TextEditingController(text: 'A')
        ..relationshipTextFieldTextController =
            TextEditingController(text: 'B')
        ..textController10 = TextEditingController(text: '+91')
        ..emergencycontactTextFieldTextController1 =
            TextEditingController(text: '1')
        ..emergencycontactTextFieldTextController2 =
            TextEditingController(text: 'not-an-email');

      // Country has no validator (never fails); bad email fails.
      expect(iameFailingFieldKeys(ctx, model.addressFields), [
        model.streetLaneShakeKey,
        model.stateTextFieldShakeKey,
        model.emergencyEmailShakeKey,
      ]);

      model.fmsciLicenseTextController = TextEditingController(text: 'AB');
      expect(iameFailingFieldKeys(ctx, model.basicInfoFields),
          [model.fmsciLicenseShakeKey]);
      model.fmsciLicenseTextController!.text = 'ABC';
      expect(iameFailingFieldKeys(ctx, model.basicInfoFields), isEmpty);

      // Controllers not built yet count as empty (validator sees null).
      expect(iameFailingFieldKeys(ctx, model.entrantFields), [
        model.entrantManagerShakeKey,
        model.entrantMobileShakeKey,
        model.entrantemailShakeKey,
        model.entrantFmsciShakeKey,
      ]);
      model.paymentRefernceTextController = TextEditingController(text: 'UTR1');
      expect(iameFailingFieldKeys(ctx, model.paymentFields), isEmpty);
    });

    test('payment input -> shake key', () {
      final model = IameRegistrationModel();
      addTearDown(model.dispose);
      expect(model.paymentInputShakeKey(IamePaymentInput.mode),
          model.tyrePaymentModeShakeKey);
      expect(model.paymentInputShakeKey(IamePaymentInput.date),
          model.paymentDateShakeKey);
      expect(model.paymentInputShakeKey(IamePaymentInput.declaration),
          model.declarationShakeKey);
    });

    test('saveTick is disposed with the model (show() is then a no-op)', () {
      final model = IameRegistrationModel()..dispose();
      model.saveTick.show();
      expect(model.saveTick.showing, isFalse);
    });
  });

  group('iame_registration_widget source pins', () {
    final flat = _flat(_widgetPath);

    test('one tick, right after the page-6 "Saved." message', () {
      expect('.show()'.allMatches(flat), hasLength(1));
      expect(
        flat,
        contains("showAppMessage(context,'Saved.',type:AppMessageType.success,"
            'duration:constDuration(seconds:2));_model.saveTick.show();}else{'
            "showAppMessage(context,'Pleasechoosethepaymentmodeandthetransactiondate.');"),
      );
      expect('successTick:'.allMatches(flat), hasLength(1));
      expect(flat, contains("text:'Save',successTick:_model.saveTick,"));
    });

    test('no tick on Submit (it navigates away)', () {
      final submit = flat.substring(flat.indexOf("text:'Save',"));
      expect(submit, isNot(contains('saveTick.show')));
    });

    test('validate() refusals reveal the fields, then return as before', () {
      for (final pair in [
        ['formKey2', 'basicInfoFields'],
        ['formKey4', 'addressFields'],
        ['formKey1', 'entrantFields'],
        ['formKey3', 'paymentFields'],
      ]) {
        expect(
          flat,
          contains('_model.${pair[0]}.currentState!.validate()){'
              'revealIameInvalidFields(context,_model.${pair[1]});return;}'),
          reason: pair[0],
        );
      }
      // formKey5 (racing numbers) has no validated text field: unchanged.
      expect(
          flat, contains('_model.formKey5.currentState!.validate()){return;}'));
    });

    test('other refusals: message kept, reveal added, return kept', () {
      expect(
        flat,
        contains("'PleasechooseyourRacingNumberOption1.',);"
            'revealFirstProblem(_model.psAvailableNumber.isEmpty'
            '?_model.numbersSectionShakeKey:_model.no1DropDownShakeKey);return;}'),
      );
      expect(
        flat,
        contains("'Pleaseuploadthepaymentscreenshotbeforesubmitting.');"
            'revealFirstProblem(_model.paymentProofShakeKey);return;}'),
      );
      expect(
        flat,
        contains("'Pleasechoosethepaymentmodeandthetransactiondate,andacceptthedeclaration.');"
            'finalmissing=iameFirstMissingPaymentInput('),
      );
    });

    test('system errors (missing id, save failed) stay message-only', () {
      expect(
        flat,
        contains('showAppMessage(context,kRegistrationMissingIdMessage);return;}'),
      );
      expect(
        flat,
        contains('showAppMessage(context,kRegistrationSaveFailedMessage);}return;}'),
      );
    });

    test('every shake key used by the model is mounted exactly once', () {
      for (final key in [
        'fmsciLicenseShakeKey',
        'no1DropDownShakeKey',
        'numbersSectionShakeKey',
        'addressLaneShakeKey',
        'streetLaneShakeKey',
        'cityTextShakeKey',
        'stateTextFieldShakeKey',
        'zipcodeTextFieldShakeKey',
        'countryTextFieldShakeKey',
        'emergencyTextFieldShakeKey',
        'relationshipTextFieldShakeKey',
        'emergencyCodeShakeKey',
        'emergencyPhoneShakeKey',
        'emergencyEmailShakeKey',
        'entrantManagerShakeKey',
        'entrantMobileShakeKey',
        'entrantemailShakeKey',
        'entrantFmsciShakeKey',
        'tyrePaymentModeShakeKey',
        'paymentDateShakeKey',
        'paymentRefernceShakeKey',
        'paymentProofShakeKey',
        'declarationShakeKey',
      ]) {
        expect('AppShakeTarget(key:_model.$key,'.allMatches(flat),
            hasLength(1),
            reason: key);
      }
    });
  });

  group('iame_event_registration sheet source pins', () {
    final flat = _flat(_sheetPath);

    test('Register refusals keep the inline error and reveal the dropdown', () {
      expect(
        flat,
        contains("'Pleasechooseyourentrycategory.');"
            'revealFirstProblem(_model.categoryShakeKey);return;}'),
      );
      expect(
        flat,
        contains("'Pleasechooseyourteam.');"
            'revealFirstProblem(_model.teamNameShakeKey);return;}'),
      );
      expect(
        flat,
        contains("'Youhavealreadyregisteredforthiscategoryinthisevent.');"
            'revealFirstProblem(_model.categoryShakeKey);}else{'),
      );
      expect(flat, contains('AppShakeTarget(key:_model.categoryShakeKey,'));
      expect(flat, contains('AppShakeTarget(key:_model.teamNameShakeKey,'));
      expect(flat, isNot(contains('successTick')));
    });
  });

  test('AppShakeTarget is the feedback wrapper used (import present)', () {
    expect(_read(_widgetPath),
        contains("import '/flutter_flow/app_form_feedback.dart';"));
    expect(AppShakeTarget, isNotNull);
  });
}
