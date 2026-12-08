// Form feedback on sealing + tyre lots (2026-12-09) and the plain SnackBar ->
// showAppMessage conversions (sealing, scrutineer landing, profile pages).
// Pure helper tests plus source pins (no backend).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/scruitneer_pages/sealing_pages/engine_seal_page/engine_seal_helpers.dart';

const _sealing = 'lib/pages/scruitneer_pages/sealing_pages';
const _kartingSealing = '$_sealing/karting_sealing/karting_sealing_widget.dart';
const _createKarting =
    '$_sealing/components/create_karting_component/create_karting_component_widget.dart';
const _engineSeal = '$_sealing/engine_seal_page/engine_seal_page_widget.dart';
const _tyreTabs = 'lib/pages/scruitneer_pages/tyre_lots_page/tyre_lots_tabs.dart';
const _landing =
    'lib/pages/scruitneer_pages/scruitneer_landing/scruitneer_landing_widget.dart';
const _editProfile =
    'lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart';
const _createProfile =
    'lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart';

String _src(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

/// Whitespace-free source, so pins don't depend on line wrapping.
String _flat(String path) => _src(path).replaceAll(RegExp(r'\s+'), '');

/// Needles are compared whitespace-free too (see [_flat]).
String _w(String s) => s.replaceAll(RegExp(r'\s+'), '');

int _count(String haystack, String needle) =>
    _w(needle).allMatches(haystack).length;

bool _has(String flat, String needle) => flat.contains(_w(needle));

/// A real `SnackBar(` (not `hideCurrentSnackBar(`).
bool _hasPlainSnackBar(String path) =>
    RegExp(r'\bSnackBar\(').hasMatch(_src(path));

void main() {
  group('engineSealMissingItems', () {
    test('nothing missing -> empty', () {
      expect(
          engineSealMissingItems(
              repSignature: 'r', scrutineerSignature: 's',
              idCardPhotoPresent: true),
          isEmpty);
    });

    test('null and empty signatures count as missing, in form order', () {
      expect(
          engineSealMissingItems(
              repSignature: null, scrutineerSignature: '',
              idCardPhotoPresent: false),
          [
            EngineSealMissing.idCardPhoto,
            EngineSealMissing.repSignature,
            EngineSealMissing.scrutineerSignature,
          ]);
      expect(
          engineSealMissingItems(
              repSignature: 'r', scrutineerSignature: null,
              idCardPhotoPresent: true),
          [EngineSealMissing.scrutineerSignature]);
      expect(
          engineSealMissingItems(
              repSignature: '', scrutineerSignature: 's',
              idCardPhotoPresent: true),
          [EngineSealMissing.repSignature]);
    });
  });

  group('karting sealing: 7 section saves', () {
    const sections = {
      'Saved Crank Case Checks': '_crankCaseSaveTick',
      'Saved Balance Shaft Checks': '_balanceShaftSaveTick',
      'Saved Crank Shaft Checks': '_crankShaftSaveTick',
      'Saved Piston Checks': '_pistonSaveTick',
      'Saved Cylinder Checks': '_cylinderSaveTick',
      'Saved Inlet Checks': '_inletSaveTick',
      'Saved Squish Cap Checks': '_squishGapSaveTick',
    };

    test('no plain SnackBar left', () {
      expect(_hasPlainSnackBar(_kartingSealing), isFalse);
    });

    for (final MapEntry(key: msg, value: tick) in sections.entries) {
      test('$msg: success message, same 3.9 s, then the tick', () {
        final flat = _flat(_kartingSealing);
        expect(
            _count(
                flat,
                "showAppMessage(context,'$msg',type:AppMessageType.success,"
                "duration:Duration(milliseconds:3900),);$tick.show();"),
            1);
        // One button wears this tick, and the tick is shown only once.
        expect(_count(flat, 'successTick:$tick,'), 1);
        expect(_count(flat, '$tick.show()'), 1);
        expect(_count(flat, '$tick.dispose()'), 1);
      });
    }

    test('ticks sit on the section Save buttons (after the message)', () {
      final src = _src(_kartingSealing);
      for (final MapEntry(key: msg, value: tick) in sections.entries) {
        final m = src.indexOf("'$msg'");
        final t = src.indexOf('successTick: $tick,');
        expect(t, greaterThan(m), reason: tick);
        final label = src.indexOf("'Save ", t);
        expect(src.substring(t, label).contains('\n'), isTrue);
        expect(src.substring(t, label).split('\n').length, lessThan(4),
            reason: '$tick next to the button text');
      }
    });
  });

  group('create karting component', () {
    test('team refusal: same text / 4 s as an error, then the team dropdown',
        () {
      final flat = _flat(_createKarting);
      expect(_hasPlainSnackBar(_createKarting), isFalse);
      expect(
          _has(flat, "showAppMessage(context,'PleasechoosetheTeamName.',"
              'type:AppMessageType.error,'
              'duration:Duration(milliseconds:4000),);'
              'revealFirstProblem(_teamShakeKey);'),
          isTrue);
    });

    test('silent refusals shake their own dropdown, no new messages', () {
      final flat = _flat(_createKarting);
      for (final (field, key) in [
        ('eventNameValue', '_eventShakeKey'),
        ('roundNumberValue', '_roundShakeKey'),
        ('yearValue', '_yearShakeKey'),
        ('categoryValue', '_categoryShakeKey'),
      ]) {
        expect(
            _has(flat, 'if(_model.$field==null){_model.formValidator=false;'
                'safeSetState((){});revealFirstProblem($key);return;}'),
            isTrue,
            reason: field);
        expect(_count(flat, 'key:$key,'), 1, reason: field);
      }
      expect(_count(flat, 'showAppMessage('), 1);
      expect(
          _has(flat, 'safeSetState(()=>_model.formValidator=false);'
              '//EngineNumberistheonlyvalidatedfield.'
              'revealFirstProblem(_engineNumberShakeKey);return;'),
          isTrue);
    });
  });

  group('engine seal page', () {
    test('validate refusal reveals the seal-number fields', () {
      final flat = _flat(_engineSeal);
      expect(
          _has(flat, 'safeSetState(()=>_model.sealFormValidator=false);'
              '_revealInvalidSealFields();return;'),
          isTrue);
      for (final k in ['_seal1ShakeKey', '_seal2ShakeKey', '_seal3ShakeKey']) {
        expect(_count(flat, 'key:$k,'), 1, reason: k);
      }
    });

    test("'Sign Missing !!' reveal runs after the dialog closes", () {
      final src = _src(_engineSeal);
      final title = src.indexOf("'Sign Missing !!'");
      final reveal = src.indexOf('_revealMissingSignOrPhoto();');
      final missing = src.indexOf("'Missing !!'");
      expect(title, greaterThan(0));
      expect(reveal, greaterThan(title));
      expect(missing, greaterThan(reveal));
      // Directly after the awaited showDialog(...);
      final before = src.substring(title, reveal);
      expect(before.trimRight().endsWith(');'), isTrue);
      expect(_count(src, '_revealMissingSignOrPhoto();'), 1);
      for (final k in [
        '_idCardPhotoShakeKey',
        '_repSignatureShakeKey',
        '_scrutineerSignatureShakeKey',
      ]) {
        expect(_count(_flat(_engineSeal), 'key:$k,'), 1, reason: k);
      }
    });

    test('Seal navigates: no tick', () {
      expect(_src(_engineSeal).contains('AppSuccessTick'), isFalse);
    });
  });

  group('tyre lots', () {
    test('Save lot tick right after the saved message only', () {
      final flat = _flat(_tyreTabs);
      expect(
          _has(flat, 'showAppMessage(context,kTyreLotSavedMessage,'
              'type:AppMessageType.success);_saveTick.show();}else{'),
          isTrue);
      expect(_count(flat, '_saveTick.show()'), 1);
      expect(_count(flat, 'successTick:_saveTick,'), 1);
    });

    test('refusals keep their message and reveal the target', () {
      final flat = _flat(_tyreTabs);
      expect(
          _has(flat, 'showAppMessage(context,kTyreNoCompNoMessage);'
              'revealFirstProblem(_compNoKey(entry));return;'),
          isTrue);
      expect(
          _count(flat,
              'showAppMessage(context,blocked);revealFirstProblem(_scanBoxKey);'),
          2);
    });
  });

  group('plain SnackBars converted with the same text and duration', () {
    test('scrutineer landing refresh failure', () {
      final flat = _flat(_landing);
      expect(_hasPlainSnackBar(_landing), isFalse);
      expect(
          _has(flat, 'showAppMessage(context,"Couldn\'trefresh.Checkyourconnection.",'
              'type:AppMessageType.error,'
              'duration:constDuration(milliseconds:4000),);'),
          isTrue);
    });

    for (final path in [_editProfile, _createProfile]) {
      test(path.split('/').last, () {
        final flat = _flat(path);
        expect(_hasPlainSnackBar(path), isFalse);
        expect(
            _has(flat, "showAppMessage(context,'Profilehasbeenupdated!',"
                'type:AppMessageType.success,'
                'duration:Duration(milliseconds:4000),);'),
            isTrue);
        expect(
            _has(flat, "showAppMessage(context,"
                "'ProfilePhoto/DOB/BloodGroup/GenderMissing!!',"
                'type:AppMessageType.error,'
                'duration:Duration(milliseconds:4000),);'),
            isTrue);
      });
    }
  });
}
