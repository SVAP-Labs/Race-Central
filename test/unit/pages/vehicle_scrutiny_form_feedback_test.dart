// Form feedback on the 5 vehicle scrutiny forms (2026-12-08): save ticks only
// after a save that keeps the page, shake + scroll on refused saves. Helper
// tests plus source pins on the forms (no backend).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/app_form_feedback.dart';
import 'package:race_central/pages/user_pages/01_vehicle_scrutiny_pages/vehicle_scrutiny_helpers.dart';

const _dir = 'lib/pages/user_pages/01_vehicle_scrutiny_pages';
const _jkForms = [
  'onemake4_w_scrutiny_form',
  'open_wheel_vehicle_scrutiny',
  'touring_vehicle_scrutiny',
  'two_wheeler_scrutiny',
];

String _src(String form) =>
    File('$_dir/$form/${form}_widget.dart').readAsStringSync().replaceAll('\r\n', '\n');

/// Code of the FFButtonWidget whose `text:` is [label] (from the button
/// start to the label).
String _button(String src, String label) {
  final t = src.indexOf("text: '$label'");
  expect(t, greaterThan(0), reason: label);
  final b = src.lastIndexOf('FFButtonWidget(', t);
  return src.substring(b, t);
}

void main() {
  group('failingVehicleShakeTargets', () {
    final a = GlobalKey<AppShakeTargetState>();
    final b = GlobalKey<AppShakeTargetState>();
    final c = GlobalKey<AppShakeTargetState>();

    test('keeps form order and only failing, built targets', () {
      expect(
          failingVehicleShakeTargets([(a, false), (b, true), (c, true)],
              isBuilt: (_) => true),
          [b, c]);
      expect(
          failingVehicleShakeTargets([(a, true), (b, true), (c, false)],
              isBuilt: (k) => k != a),
          [b]);
      expect(
          failingVehicleShakeTargets([(a, false), (b, false)],
              isBuilt: (_) => true),
          isEmpty);
    });

    test('default isBuilt skips keys that are not in the tree', () {
      expect(failingVehicleShakeTargets([(a, true)]), isEmpty);
    });
  });

  testWidgets('vehicleTextFieldFails runs the validator on the text',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    String? required(BuildContext _, String? v) =>
        (v == null || v.isEmpty) ? 'Required' : null;
    final empty = TextEditingController();
    final filled = TextEditingController(text: 'X1');
    expect(vehicleTextFieldFails(context, required, empty), isTrue);
    expect(vehicleTextFieldFails(context, required, filled), isFalse);
    expect(vehicleTextFieldFails(context, null, empty), isFalse);
    expect(vehicleTextFieldFails(context, required, null), isTrue);
  });

  testWidgets('revealFailingVehicleFields scrolls to the first failing field',
      (tester) async {
    final keys = List.generate(3, (_) => GlobalKey<AppShakeTargetState>());
    final controller = ScrollController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          controller: controller,
          child: Column(children: [
            for (final k in keys)
              AppShakeTarget(key: k, child: const SizedBox(height: 900)),
          ]),
        ),
      ),
    ));
    expect(controller.offset, 0);
    revealFailingVehicleFields(
        [(keys[0], false), (keys[1], true), (keys[2], true)]);
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));
    // Nothing failing: no scroll.
    controller.jumpTo(0);
    revealFailingVehicleFields([(keys[1], false)]);
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  group('source pins', () {
    for (final form in _jkForms) {
      test('$form: ticks only after the stay-on-page success messages', () {
        final src = _src(form);
        expect(_button(src, 'Save Scrutiny Check'),
            contains('successTick: _scrutinyTick,'));
        expect(_button(src, 'Save Draft'), contains('successTick: _draftTick,'));
        expect(_button(src, 'Submit for Scrutiny'),
            isNot(contains('successTick')));
        expect(
            RegExp(r"showAppMessage\(context, 'Scrutiny check saved\.',\s*type: AppMessageType\.success\);\s*_scrutinyTick\.show\(\);\s*_reloadRows\(\);")
                .hasMatch(src),
            isTrue);
        expect(
            RegExp(r"showAppMessage\(context, 'Draft saved\.',\s*type: AppMessageType\.success\);\s*_draftTick\.show\(\);\s*_reloadRows\(\);")
                .hasMatch(src),
            isTrue);
        expect('.show();'.allMatches(src).length, 2);
      });

      test('$form: refusals reveal the problem next to the message', () {
        final src = _src(form);
        expect(
            RegExp(r'_saving = false;\s*showAppMessage\(context, kScrutineerSignatureRequiredMessage\);\s*revealFirstProblem\(_signatureShakeKey\);\s*return;')
                .hasMatch(src),
            isTrue);
        expect(
            RegExp(r"title: 'Missing details',\s*message: 'Some details are not filled\.',\s*\);\s*if \(mounted\) _revealSubmitProblems\(\);\s*\}")
                .hasMatch(src),
            isTrue);
        expect('AppShakeTarget(key: _signatureShakeKey'.allMatches(src).length,
            1);
      });
    }

    test('submit reveal covers the standard dropdowns each form checks', () {
      final ow = _src('open_wheel_vehicle_scrutiny');
      final m4 = _src('onemake4_w_scrutiny_form');
      final tr = _src('touring_vehicle_scrutiny');
      for (final src in [ow, m4, tr]) {
        expect(src, contains('(_seatStandardShakeKey, _model.seatStandardValue == null)'));
        expect(src, contains('(_seatbeltStandardShakeKey, _model.seatbeltStandardValue == null)'));
      }
      expect(tr, contains('(_makeModelShakeKey, _model.makeModelValue == null)'));
    });

    test('kart: ticks in _saveScrutinyCheck / _saveDraft, none on submit', () {
      final src = _src('kart_scrutinycheck');
      expect(
          RegExp(r'kKartScrutinySavedMessage,\s*type: AppMessageType\.success,\s*\);\s*_scrutinyTick\.show\(\);\s*_refreshKartRow\(\);')
              .hasMatch(src),
          isTrue);
      expect(
          RegExp(r'kKartDraftSavedMessage,\s*type: AppMessageType\.success,\s*\);\s*_draftTick\.show\(\);\s*_refreshKartRow\(\);')
              .hasMatch(src),
          isTrue);
      expect('.show();'.allMatches(src).length, 2);
      expect(_button(src, 'Save Scrutiny Check'),
          contains('successTick: _scrutinyTick,'));
      expect(_button(src, 'Save Draft'), contains('successTick: _draftTick,'));
      expect(_button(src, 'Submit for Scrutiny'), isNot(contains('successTick')));
      expect(
          RegExp(r'showAppMessage\(context, kScrutineerSignatureRequiredMessage\);\s*revealFirstProblem\(_signatureShakeKey\);\s*return;')
              .hasMatch(src),
          isTrue);
      expect(
          RegExp(r'await _showMissingDetails\(\);\s*if \(mounted\) _revealSubmitProblems\(\);\s*return;')
              .hasMatch(src),
          isTrue);
    });
  });
}
