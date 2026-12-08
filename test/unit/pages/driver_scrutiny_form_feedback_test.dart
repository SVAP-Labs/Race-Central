// Form feedback wiring in the three driver scrutiny forms (2026-12-08):
// save ticks only after a successful stay-on-page save, scroll + shake next
// to the existing refusals. Source pins (the forms query Supabase directly,
// so they are not pumped here) + the pure duplicate-serial helper.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/02_driver_scruitny_pages/driver_scrutiny_helpers.dart';

void main() {
  group('duplicateGearSerialIndexes', () {
    const message =
        'These serial numbers are already used by another driver at this event:'
        '\n\n• Helmet "H-1" matches "H-1" of Entry #7 (Touring)'
        '\n• Overalls "OV9" matches "OV9" of another entry (F4)';

    test('finds the quoted serials in field order', () {
      expect(duplicateGearSerialIndexes(message, ['H-1', 'FHR2', 'OV9']),
          [0, 2]);
    });

    test('empty / null serials never match', () {
      expect(duplicateGearSerialIndexes(message, ['', null, 'X']), isEmpty);
    });

    test('serial shown only as the other serial does not count', () {
      const m = '• Helmet "abc" matches "ABC" of another entry (F4)';
      expect(duplicateGearSerialIndexes(m, ['ABC']), isEmpty);
      expect(duplicateGearSerialIndexes(m, ['abc']), [0]);
    });

    test('driver wording (no quotes) → nothing determinable', () {
      const m = 'The serial number for Helmet is already registered by '
          'another competitor at this event.';
      expect(duplicateGearSerialIndexes(m, ['H-1']), isEmpty);
    });
  });

  group('form sources', () {
    const dir = 'lib/pages/user_pages/02_driver_scruitny_pages/';
    String src(String f) => File('$dir$f').readAsStringSync();
    final forms = {
      'adult': src(
          'adult_driver_scrutinycheck/adult_driver_scrutinycheck_widget.dart'),
      'kart': src(
          'kart_driver_scrutinycheck/kart_driver_scrutinycheck_widget.dart'),
      'two_wheel': src(
          'two_wheel_driver_scrutinycheck/two_wheel_driver_scrutinycheck_widget.dart'),
    };
    String norm(String s) => s.replaceAll(RegExp(r'\s+'), ' ');

    forms.forEach((name, raw) {
      final s = norm(raw);

      test('$name: draft tick right after the draft success message', () {
        expect(
            s.contains('showAppMessage(context, kDriverDraftSavedMessage, '
                'type: AppMessageType.success); _draftTick.show(); '
                '_reloadRows(); }, text: \'Save Draft\', '
                'successTick: _draftTick,'),
            isTrue);
        expect('_draftTick.show()'.allMatches(s).length, 1);
      });

      test('$name: approvals tick right after the saved message', () {
        expect(
            s.contains('showAppMessage(context, kDriverScrutinySavedMessage, '
                'type: AppMessageType.success); _approvalsTick.show(); '
                '_reloadRows(); }, text: \'Save Approvals\', '
                'successTick: _approvalsTick,'),
            isTrue);
        expect('_approvalsTick.show()'.allMatches(s).length, 1);
      });

      test('$name: ticks disposed with the page', () {
        expect(s.contains('_draftTick.dispose(); _approvalsTick.dispose();'),
            isTrue);
      });

      test('$name: Submit navigates, no tick on that button', () {
        final submit = s.substring(
            s.indexOf("text: 'Save Draft'"), s.indexOf("text: 'Submit for Scrutiny'"));
        expect(submit.contains('context.goNamed(UserEventsListPageWidget'),
            isTrue);
        expect(submit.contains('Tick.show()'), isFalse);
      });

      test('$name: signature refusal reveals the driver-signature box', () {
        expect(
            s.contains('showAppMessage(context, kDriverSignatureRequiredMessage); '
                'unawaited(revealFirstProblem(_driverSignatureKey)); return;'),
            isTrue);
        expect(s.contains('AppShakeTarget(key: _driverSignatureKey, '
                'child: AuthUserStreamWidget('),
            isTrue);
      });
    });

    for (final name in ['adult', 'kart']) {
      test('$name: Submit refusal reveals after the Details missing dialog', () {
        final s = norm(forms[name]!);
        expect(
            s.contains('message: kDriverDetailsMissingMessage, ); '
                'if (mounted) { _revealSubmitProblems(); } }'),
            isTrue);
      });
    }

    test('adult: duplicate gear → reveal after both dialogs, no write, no tick',
        () {
      final s = norm(forms['adult']!);
      expect(
          s.contains('message: kDriverChangesNotSavedMessage, ); '
              'if (mounted) { _revealDuplicateGear(duplicateGear); } return; }'),
          isTrue);
    });

    test('adult: every gear target is wrapped once', () {
      final s = forms['adult']!;
      for (final k in [
        '_helmetStandardKey', '_helmetSerialKey', '_fhrStandardKey',
        '_fhrSerialKey', '_overallsStandardKey', '_overallsSerialKey',
        '_balaclavaStandardKey', '_undergarmentsStandardKey',
        '_glovesStandardKey', '_shoesStandardKey', '_socksStandardKey',
      ]) {
        expect('AppShakeTarget(key: $k,'.allMatches(s).length, 1, reason: k);
      }
    });

    test('kart: every Submit-checked target is wrapped once', () {
      final s = forms['kart']!;
      for (final k in [
        '_helmetSerialKey', '_overallsStandardKey', '_overallsSerialKey',
        '_glovesStandardKey', '_shoesStandardKey', '_bodyProtStandardKey',
        '_bodyProtSerialKey',
      ]) {
        expect('AppShakeTarget(key: $k,'.allMatches(s).length, 1, reason: k);
      }
    });
  });
}
