// IAME entry form view-only lock (IA1, user 2026-11-29): any status except
// pending_submission locks every input. The page itself queries Supabase
// directly, so this pins the helpers and the locked-widget patterns it uses.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/flutter_flow_drop_down.dart';
import 'package:race_central/flutter_flow/flutter_flow_radio_button.dart';
import 'package:race_central/flutter_flow/form_field_controller.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_form_helpers.dart';

const _gold = Color(0xFFAA8800);
const _grey = Color(0xFF777777);
const _text = TextStyle(fontSize: 14, color: Color(0xFF101213));

void main() {
  group('iameFormLocked', () {
    test('only pending_submission is editable', () {
      expect(iameFormLocked('pending_submission'), isFalse);
      expect(iameFormLocked('submitted'), isTrue);
      expect(iameFormLocked('approved'), isTrue);
      expect(iameFormLocked('rejected'), isTrue);
    });
    test('no registration row is locked (same as the declaration lock)', () {
      expect(iameFormLocked(null), isTrue);
    });
    test('exact match, no trimming or case folding', () {
      expect(iameFormLocked('Pending_submission'), isTrue);
      expect(iameFormLocked(' pending_submission'), isTrue);
      expect(iameFormLocked(''), isTrue);
    });
  });

  group('iameLockedNumberOptions', () {
    test('saved number already offered: list unchanged (same instance)', () {
      final options = ['5', '7'];
      expect(identical(iameLockedNumberOptions(options, '7'), options), isTrue);
    });
    test('saved number missing (e.g. rejected entry): appended', () {
      final options = ['5', '6'];
      expect(iameLockedNumberOptions(options, '7'), ['5', '6', '7']);
      expect(options, ['5', '6'], reason: 'input list is not modified');
    });
    test('RPC not loaded yet: the saved number alone', () {
      expect(iameLockedNumberOptions(const [], '12'), ['12']);
    });
    test('"not picked" values are not added (stay blank as before)', () {
      for (final v in [null, '', ' ', '0', '-']) {
        expect(iameLockedNumberOptions(const ['5'], v), ['5'], reason: '$v');
      }
    });
  });

  group('locked widgets', () {
    testWidgets('locked radio: tap does nothing, brand colours kept',
        (tester) async {
      final controller = FormFieldController<String>('No');
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: keepRadioColoursWhenLocked(
            locked: true,
            selected: _gold,
            unselected: _grey,
            child: FlutterFlowRadioButton(
              options: const ['Yes', 'No'],
              onChanged: null,
              controller: controller,
              textStyle: _text,
              radioButtonColor: _gold,
              inactiveRadioButtonColor: _grey,
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Yes'));
      await tester.pump();
      expect(controller.value, 'No');

      final ctx = tester.element(find.byType(Radio<String>).first);
      final fill = Theme.of(ctx).radioTheme.fillColor!;
      expect(fill.resolve({WidgetState.disabled, WidgetState.selected}), _gold);
      expect(fill.resolve({WidgetState.disabled}), _grey);
      expect(fill.resolve({WidgetState.selected}), isNull,
          reason: 'enabled states keep the radio defaults');
    });

    testWidgets('not locked: child returned as is (no Theme added)',
        (tester) async {
      const child = SizedBox(key: Key('child'));
      final w = keepRadioColoursWhenLocked(
        locked: false,
        selected: _gold,
        unselected: _grey,
        child: child,
      );
      expect(identical(w, child), isTrue);
    });

    testWidgets('locked text field: read-only, text kept, not greyed',
        (tester) async {
      final controller = TextEditingController(text: 'FMSCI-123');
      addTearDown(controller.dispose);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TextFormField(
            controller: controller,
            readOnly: true,
            enabled: true,
            style: _text,
          ),
        ),
      ));
      await tester.showKeyboard(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), 'changed');
      await tester.pump();
      expect(controller.text, 'FMSCI-123');
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.readOnly, isTrue);
      expect(editable.style.color, _text.color);
    });

    testWidgets('locked number dropdown shows the saved number',
        (tester) async {
      final controller = FormFieldController<String>('7');
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FlutterFlowDropDown<String>(
            controller: controller,
            options: iameLockedNumberOptions(const ['5', '6'], '7'),
            onChanged: (_) {},
            disabled: true,
            textStyle: _text,
            hintText: 'Select...',
            elevation: 2,
            borderWidth: 1,
            borderRadius: 8,
            borderColor: _grey,
            margin: EdgeInsets.zero,
            width: 125,
            height: 40,
          ),
        ),
      ));
      expect(find.text('7'), findsOneWidget);
      expect(find.text('Select...'), findsNothing);
      await tester.tap(find.text('7'));
      await tester.pumpAndSettle();
      expect(find.text('5'), findsNothing, reason: 'menu does not open');
      expect(controller.value, '7');
    });

    testWidgets('without the saved number the locked dropdown is blank',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: FlutterFlowDropDown<String>(
            controller: FormFieldController<String>('7'),
            options: const ['5', '6'],
            onChanged: (_) {},
            disabled: true,
            textStyle: _text,
            hintText: 'Select...',
            elevation: 2,
            borderWidth: 1,
            borderRadius: 8,
            borderColor: _grey,
            margin: EdgeInsets.zero,
            width: 125,
            height: 40,
          ),
        ),
      ));
      expect(find.text('7'), findsNothing);
      expect(find.text('Select...'), findsOneWidget);
    });
  });
}
