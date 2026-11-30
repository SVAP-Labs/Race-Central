// Scrutiny form rules (user decisions 2026-11-30, decisions.md): C2b "Check
// all", C2c scrutineer signature needed to approve (vehicle forms only), C4
// approved row locks the form for the driver. Pure rules, the two shared
// widgets and source checks on the 8 forms (no backend).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/02_driver_scruitny_pages/driver_scrutiny_helpers.dart' show kDriverSignatureRequiredMessage;
import 'package:race_central/pages/user_pages/scrutiny_form_helpers.dart';

void main() {
  group('scrutineerSignatureMissingForApproval (C2c)', () {
    test('approve without any signature → refused', () {
      for (final (drawn, saved) in [
        (null, null),
        ('', null),
        (null, ''),
        ('', ''),
      ]) {
        expect(
          scrutineerSignatureMissingForApproval(
              passed: true, drawnSignature: drawn, savedSignature: saved),
          isTrue,
          reason: 'drawn "$drawn", saved "$saved"',
        );
      }
    });

    test('approve with a drawn or a saved signature → allowed', () {
      expect(
          scrutineerSignatureMissingForApproval(
              passed: true, drawnSignature: 'https://s/1', savedSignature: null),
          isFalse);
      expect(
          scrutineerSignatureMissingForApproval(
              passed: true, drawnSignature: '', savedSignature: 'https://s/0'),
          isFalse);
    });

    test('Scrutiny OK off / unset never needs a signature', () {
      for (final passed in [false, null]) {
        expect(
            scrutineerSignatureMissingForApproval(
                passed: passed, drawnSignature: null, savedSignature: null),
            isFalse);
      }
    });

    test('message text', () {
      expect(kScrutineerSignatureRequiredMessage,
          'Scrutineer signature is required to approve.');
    });
  });

  group('scrutinyLockedForDriver / showDriverScrutinyActions (C4)', () {
    test('driver: locked only when the saved row is approved', () {
      expect(scrutinyLockedForDriver(isScrutineer: false, savedPassed: true),
          isTrue);
      expect(scrutinyLockedForDriver(isScrutineer: false, savedPassed: false),
          isFalse);
      expect(scrutinyLockedForDriver(isScrutineer: false, savedPassed: null),
          isFalse);
    });

    test('scrutineer is never locked', () {
      for (final p in [true, false, null]) {
        expect(scrutinyLockedForDriver(isScrutineer: true, savedPassed: p),
            isFalse);
      }
    });

    test('driver buttons: only while not submitted and not locked', () {
      expect(showDriverScrutinyActions(isSubmited: false, locked: false),
          isTrue);
      // Approved before the driver submitted (C2a) → hidden.
      expect(
          showDriverScrutinyActions(isSubmited: false, locked: true), isFalse);
      // After submit: hidden as before.
      expect(
          showDriverScrutinyActions(isSubmited: true, locked: false), isFalse);
      expect(
          showDriverScrutinyActions(isSubmited: null, locked: false), isFalse);
    });
  });

  group('shared widgets', () {
    testWidgets('Check all button: label, 44 px, calls onPressed',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Center(child: ScrutinyCheckAllButton(onPressed: () => taps++)),
        ),
      ));
      expect(find.text(kScrutinyCheckAllLabel), findsOneWidget);
      expect(kScrutinyCheckAllLabel, 'Check all');
      expect(tester.getSize(find.byType(OutlinedButton)).height,
          greaterThanOrEqualTo(44.0));
      await tester.tap(find.text(kScrutinyCheckAllLabel));
      expect(taps, 1);
    });

    testWidgets('approved notice shows the lock message', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: ScrutinyApprovedNotice()),
      ));
      expect(find.text(kScrutinyApprovedLockedMessage), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    });
  });

  group('form sources', () {
    const v = 'lib/pages/user_pages/01_vehicle_scrutiny_pages';
    const d = 'lib/pages/user_pages/02_driver_scruitny_pages';
    const vehicleForms = [
      '$v/kart_scrutinycheck/kart_scrutinycheck_widget.dart',
      '$v/touring_vehicle_scrutiny/touring_vehicle_scrutiny_widget.dart',
      '$v/open_wheel_vehicle_scrutiny/open_wheel_vehicle_scrutiny_widget.dart',
      '$v/onemake4_w_scrutiny_form/onemake4_w_scrutiny_form_widget.dart',
      '$v/two_wheeler_scrutiny/two_wheeler_scrutiny_widget.dart',
    ];
    const driverForms = [
      '$d/adult_driver_scrutinycheck/adult_driver_scrutinycheck_widget.dart',
      '$d/kart_driver_scrutinycheck/kart_driver_scrutinycheck_widget.dart',
      '$d/two_wheel_driver_scrutinycheck/two_wheel_driver_scrutinycheck_widget.dart',
    ];
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    test('every form: one lock flag, notice, Check all; buttons use the rule',
        () {
      for (final p in [...vehicleForms, ...driverForms]) {
        final s = src(p);
        expect('final driverLocked = scrutinyLockedForDriver('.allMatches(s),
            hasLength(1),
            reason: p);
        expect('ScrutinyApprovedNotice()'.allMatches(s), hasLength(1),
            reason: p);
        expect('ScrutinyCheckAllButton('.allMatches(s), hasLength(1),
            reason: p);
        expect(RegExp(r'isSubmited\s*[!=]=\s*false').hasMatch(s), isFalse,
            reason: '$p: driver buttons must go through '
                'showDriverScrutinyActions');
        expect('showDriverScrutinyActions('.allMatches(s).length,
            p.contains('kart_scrutinycheck/') ? 1 : 2,
            reason: p);
        // Back arrow must never be blocked by the lock.
        expect(
            RegExp(r'if \(driverLocked\) \{\n\s*return;\n\s*\}\n\s*context\.safePop')
                .hasMatch(s),
            isFalse,
            reason: p);
      }
    });

    test('vehicle forms: Check all ticks exactly the boxes of the check list',
        () {
      for (final p in vehicleForms) {
        final s = src(p);
        final shown = RegExp(r'value: _model\s*\.(chk\w+Value)\s*\?\?=')
            .allMatches(s)
            .map((m) => m.group(1))
            .toSet();
        final ticked = RegExp(r'_model\.(chk\w+Value) = true;')
            .allMatches(s)
            .map((m) => m.group(1))
            .toSet();
        expect(shown, isNotEmpty, reason: p);
        expect(ticked, shown, reason: p);
      }
    });

    test('driver forms: Check all ticks the 5 gear boxes', () {
      for (final p in driverForms) {
        final s = src(p);
        final ticked = RegExp(r'_model\.(\w+CheckboxValue) = true;')
            .allMatches(s)
            .map((m) => m.group(1))
            .toSet();
        final shown = RegExp(r'_model\s*\.(\w+CheckboxValue)\s*\?\?=')
            .allMatches(s)
            .map((m) => m.group(1))
            .toSet();
        expect(ticked, hasLength(5), reason: p);
        expect(ticked, shown, reason: p);
      }
    });

    test('C2c signature gate: scrutineer sign on vehicle forms', () {
      for (final p in vehicleForms) {
        expect('scrutineerSignatureMissingForApproval('.allMatches(src(p)),
            hasLength(1),
            reason: p);
        expect(src(p), contains('kScrutineerSignatureRequiredMessage'),
            reason: p);
      }
    });

    test('driver forms: approving needs the driver signature (user 2026-11-30)',
        () {
      for (final p in driverForms) {
        final s = src(p);
        expect('scrutineerSignatureMissingForApproval('.allMatches(s),
            hasLength(1),
            reason: p);
        final start = s.indexOf('scrutineerSignatureMissingForApproval(');
        final end = s.indexOf('kDriverSignatureRequiredMessage', start);
        expect(end, greaterThan(start), reason: p);
        final gate = s.substring(start, end);
        expect(gate, contains('_model.workSwitchListTileValue'), reason: p);
        expect(gate, contains('_model.psSignature'), reason: p);
        expect(gate, contains('?.driverSignature'), reason: p);
        // Gate runs before the busy guard / any write of the scrutineer save.
        expect(s.indexOf('if (!_beginSave(context))', start),
            lessThan(s.indexOf('driverScrutineerResultData(', start)),
            reason: p);
      }
      expect(kDriverSignatureRequiredMessage,
          'Driver signature is required to approve.');
    });

    test('vehicle forms gate on the kart_scrutiny_check scrutineer signature',
        () {
      for (final p in vehicleForms) {
        final s = src(p);
        final gate = s.substring(
            s.indexOf('scrutineerSignatureMissingForApproval('),
            s.indexOf('kScrutineerSignatureRequiredMessage', s.indexOf(
                'scrutineerSignatureMissingForApproval(')));
        expect(gate, contains('_model.psScruitneerSignature'), reason: p);
        expect(gate, contains('.scruitneerSign'), reason: p);
      }
    });
  });
}
