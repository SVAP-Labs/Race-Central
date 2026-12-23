// Form feedback on the JK entry form (2026-12-09): save tick only on the
// Insurance page Save, shake + scroll at each refused save. Helper tests,
// one PageView layout test and source pins on the form (no backend).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/app_form_feedback.dart';
import 'package:race_central/pages/user_pages/jk_pages/jk_form_feedback.dart';

const _path =
    'lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart';

String _src() =>
    File(_path).readAsStringSync().replaceAll('\r\n', '\n');

/// Code between [message] and the next statement-ending line after it.
String _after(String src, String message, {int from = 0}) {
  final m = src.indexOf(message, from);
  expect(m, greaterThan(0), reason: message);
  final end = src.indexOf(');', m);
  final next = src.indexOf(';', end + 2);
  return src.substring(end + 2, next + 1).trim();
}

void main() {
  group('jkTouringMakeMissing (same rule as the Basic page check)', () {
    test("'' and 'NA' point at the make field", () {
      expect(jkTouringMakeMissing(''), isTrue);
      expect(jkTouringMakeMissing('NA'), isTrue);
      expect(jkTouringMakeMissing(null), isTrue);
    });
    test('a filled make points at the tyre size', () {
      expect(jkTouringMakeMissing('Honda City'), isFalse);
      expect(jkTouringMakeMissing('na'), isFalse);
    });
  });

  group('failingJkShakeTargets', () {
    final a = GlobalKey<AppShakeTargetState>();
    final b = GlobalKey<AppShakeTargetState>();
    final c = GlobalKey<AppShakeTargetState>();

    test('keeps form order and only failing, built targets', () {
      expect(
          failingJkShakeTargets([(a, false), (b, true), (c, true)],
              isBuilt: (_) => true),
          [b, c]);
      expect(
          failingJkShakeTargets([(a, true), (b, true), (c, false)],
              isBuilt: (k) => k != a),
          [b]);
      expect(failingJkShakeTargets([(a, false)], isBuilt: (_) => true),
          isEmpty);
    });
  });

  testWidgets('jkTextFieldFails runs the field validator on its text',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }));
    String? required(BuildContext _, String? v) =>
        (v == null || v.isEmpty) ? 'required' : null;
    final empty = TextEditingController();
    final filled = TextEditingController(text: 'x');
    addTearDown(empty.dispose);
    addTearDown(filled.dispose);
    expect(jkTextFieldFails(ctx, required, empty), isTrue);
    expect(jkTextFieldFails(ctx, required, filled), isFalse);
    expect(jkTextFieldFails(ctx, null, empty), isFalse);
  });

  testWidgets('reveal scrolls inside the current PageView page only',
      (tester) async {
    final key = GlobalKey<AppShakeTargetState>();
    final pages = PageController(initialPage: 1);
    final inner = ScrollController();
    addTearDown(pages.dispose);
    addTearDown(inner.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PageView(
          controller: pages,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            const SizedBox(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                controller: inner,
                child: Column(children: [
                  const SizedBox(height: 1500),
                  Row(children: [
                    const SizedBox(width: 40),
                    AppShakeTarget(
                        key: key,
                        child: const SizedBox(height: 40, width: 100)),
                  ]),
                  const SizedBox(height: 1500),
                ]),
              ),
            ),
          ],
        ),
      ),
    ));
    final pageOffset = pages.position.pixels;
    revealFirstProblem(key);
    await tester.pumpAndSettle();
    expect(pages.position.pixels, pageOffset);
    expect(inner.offset, greaterThan(0));
  });

  group('JK form wiring (source pins)', () {
    final src = _src();

    test('one tick, shown right after the Insurance Save message', () {
      expect('_insuranceSaveTick.show()'.allMatches(src).length, 1);
      expect(_after(src, "showAppMessage(context, 'Saved.',"),
          '_insuranceSaveTick.show();');
      expect('successTick:'.allMatches(src).length, 1);
      final save = src.indexOf("text: 'Save',");
      expect(src.indexOf('successTick: _insuranceSaveTick', save),
          greaterThan(save));
      expect(src.indexOf('successTick: _insuranceSaveTick', save),
          lessThan(save + 120));
      // Submit and Save & Next never tick.
      expect(_after(src, "'Entry submitted.',"), isNot(contains('Tick')));
    });

    test('every refusal message is followed by its reveal', () {
      final pairs = {
        "'Please enter the vehicle make/model and choose the tyre size.'":
            'revealFirstProblem(jkTouringMakeMissing(',
        "'Please enter your FMSCI licence number.'":
            'revealFirstProblem(_fmsciLicenseShakeKey);',
        "'Please choose your racing number (option 1).'":
            'revealFirstProblem(_no1ShakeKey);',
        "context, 'Please upload your ID proof.'":
            'revealFirstProblem(_idProofShakeKey);',
        "'Please choose your team.'": 'revealFirstProblem(_teamShakeKey);',
        "'Please upload the insurance PDF before submitting.'":
            'revealFirstProblem(_insurancePdfShakeKey);',
      };
      pairs.forEach((message, reveal) {
        expect(_after(src, message), startsWith(reveal), reason: message);
      });
      const numbers =
          "\"Numbers aren't set up for this category. Please contact the organiser.\"";
      final first = src.indexOf(numbers);
      expect(_after(src, numbers), 'revealFirstProblem(_numberSectionShakeKey);');
      expect(_after(src, numbers, from: first + 1),
          'revealFirstProblem(_numberSectionShakeKey);');
    });

    test('validate() failures reveal, then return as before', () {
      for (final (form, reveal) in [
        ('formKey4', '_revealBasicProblems();'),
        ('formKey3', '_revealAddressProblems();'),
        ('formKey1', '_revealTeamProblems();'),
      ]) {
        final v = src.indexOf('.$form\n');
        final at = src.indexOf('.validate()) {', v);
        final body = src.substring(at + 14, src.indexOf('}', at)).trim();
        expect(body.split(RegExp(r'\s+')), [reveal, 'return;'],
            reason: form);
      }
    });

    test('system errors (missing id, save failed) only show the message', () {
      final canWrite = src.substring(
          src.indexOf('bool _canWrite('), src.indexOf('Future<void> _runBusy('));
      final runBusy = src.substring(src.indexOf('Future<void> _runBusy('),
          src.indexOf('Future<List<ChampionshipTeamsRow>> _teamsFuture()'));
      expect(canWrite, isNot(contains('reveal')));
      expect(runBusy, isNot(contains('reveal')));
    });

    test('each shake key wraps exactly one widget', () {
      final keys = RegExp(r'final (_\w+ShakeKey) = GlobalKey<AppShakeTargetState>\(\);')
          .allMatches(src)
          .map((m) => m.group(1)!)
          .toList();
      expect(keys.length, 27);
      for (final k in keys) {
        // AppFileUpload(shakeKey:) wraps its block in the same AppShakeTarget
        // (J1 ID proof, J2 insurance PDF since UP1, 2026-12-23).
        expect(
            'AppShakeTarget(key: $k,'.allMatches(src).length +
                'shakeKey: $k,'.allMatches(src).length,
            1,
            reason: k);
      }
    });
  });
}
