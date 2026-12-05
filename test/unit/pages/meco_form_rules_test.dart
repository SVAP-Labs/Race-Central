// MECO entry form (PG 10, 2026-12-05) source checks. The page and sheet call
// Supabase/Firestore directly (no fake possible until S2), so these pin the
// approved fixes in the source: id guards, try/catch, cached queries, view-only
// lock, Submit gating, styled messages and the events-list routing.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/meco_pages/meco_form_helpers.dart'
    show MecoTextField, kMecoTextFieldCase;

const _form =
    'lib/pages/user_pages/meco_pages/meco_registration/meco_registration_widget.dart';
const _sheet =
    'lib/pages/user_pages/meco_pages/event_registration_component/event_registration_component_widget.dart';
const _list =
    'lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart';

String _read(String p) => File(p).readAsStringSync().replaceAll('\r\n', '\n');

/// Source without the two dead `if (false)` blocks (M22, left untouched).
String _live(String src) {
  var out = src;
  for (final marker in const [
    'queryMecoKartingSupportRecordOnce(',
    'radioButtonEventCategoriesRowList',
  ]) {
    final at = out.indexOf(marker);
    if (at < 0) continue;
    final start = out.lastIndexOf('if (false)', at);
    out = out.substring(0, start) + out.substring(at + marker.length);
  }
  return out;
}

int _count(String src, String needle) => needle.allMatches(src).length;

void main() {
  final form = _read(_form);
  final live = _live(form);
  final sheet = _read(_sheet);
  final list = _read(_list);

  group('form', () {
    test('M2: no bang on the Firestore user, every update is id-guarded', () {
      expect(form.contains('currentUserReference!'), isFalse);
      expect(form.contains('currentUserDocument!'), isFalse, reason: 'M7');
      // 7 update calls (P0, P1, P2 x2, P3, P4, P5 Save, Submit = 8 Supabase
      // updates) all inside _save(...) after a _canWrite([...]) guard.
      final updates = _count(live, '.update(');
      final saves = _count(live, 'await _save(');
      final guards = _count(live, '_canWrite([');
      expect(saves, 7, reason: 'one _save per write button');
      expect(guards, 7);
      expect(updates, greaterThanOrEqualTo(8));
    });

    test('M8: queries cached, none inline in the widget tree', () {
      expect(RegExp(r'future:\s*EventsTable\(\)').hasMatch(live), isFalse);
      expect(RegExp(r'future:\s*EventCategoriesTable\(\)').hasMatch(live),
          isFalse);
      expect(
          RegExp(r'future:\s*queryRacingControlAppSupportRecordOnce')
              .hasMatch(live),
          isFalse);
      expect(live.contains('_model.registrationRowFuture ??='), isTrue);
      expect(_count(live, 'future: _categoryFuture()'), 3);
      expect(_count(live, 'future: _eventFuture()'), 2);
      expect(live.contains('future: _categoriesFuture()'), isTrue);
      expect(live.contains('_model.supportFuture ??='), isTrue);
    });

    test('M1: refuses approved/rejected, Submit only for pending_submission',
        () {
      expect(form.contains('registrationFormRefused('), isTrue);
      expect(form.contains('_refuseEntry();'), isTrue);
      expect(form.contains('} else if (mecoCanSubmit('), isTrue);
      expect(
          form.contains(
              "This entry was rejected and can't be submitted again."),
          isTrue);
    });

    test('M15/M17: Expanded frame with the step header, no outer scroll', () {
      // Frame between the body and the step header: no outer scroll view,
      // an Expanded around the PageView area (whitespace-independent).
      final body = form.indexOf('body: SafeArea(');
      final header = form.indexOf('StepProgressHeader(', body);
      expect(body, greaterThan(0));
      expect(header, greaterThan(body));
      final frame = form.substring(body, header);
      expect(frame.contains('SingleChildScrollView'), isFalse);
      expect(frame.contains('Expanded('), isTrue);
      expect(form.indexOf('child: PageView(', header), greaterThan(header));
      expect(form.contains('height: MediaQuery.sizeOf(context).height * 0.9'),
          isFalse);
      expect(form.contains('titles: kMecoFormSteps'), isTrue);
      expect(form.contains('onPageChanged: (i) =>'), isTrue);
    });

    test('M16: every input inert when locked', () {
      expect(_count(form, 'TextFormField('), 19);
      expect(_count(form, 'readOnly: locked,'), 19);
      expect(_count(form, 'FlutterFlowDropDown<'), 5);
      expect(_count(form, 'disabled: locked,'), 5);
      expect(_count(form, 'suffixIcon: !locked && '), 15);
      expect(form.contains('suffixIcon: _model'), isFalse);
      expect(_count(form, 'onPressed: locked ? null : () async {'), 2,
          reason: 'both date pickers');
      expect(_count(form, 'lockedNumberOptions('), 2);
      expect(_count(form, 'keepRadioColoursWhenLocked('), 2);
      expect(form.contains('enabled: false'), isFalse,
          reason: 'readOnly keeps the text colour');
    });

    test('M5: date-picker cancel keeps the date', () {
      expect(_count(form, 'mecoDateAfterPicker('), 2);
      expect(form.contains('getCurrentTimestamp;\n'), isFalse);
    });

    test('M6: RPC lists parsed safely', () {
      expect(form.contains('as List?)!'), isFalse);
      expect(_count(form, 'jsonStringList(getJsonField('), 2);
    });

    test('M9: free fee skips the payment checks and saves the fee', () {
      expect(_count(live, 'final freeEntryFee =\n'), 1);
      expect(_count(live, 'final freeTyreFee =\n'), 2, reason: 'Save + Submit');
      expect(live.contains('amount: freeEntryFee ??'), isTrue);
      expect(_count(live, 'amount: freeTyreFee ??'), 2);
      // Every payment check is bypassed only for a free fee.
      expect(_count(live, 'if (freeEntryFee == null &&'), 2);
      expect(_count(live, 'if (freeEntryFee != null ||'), 2);
      expect(_count(live, 'if (freeTyreFee == null &&'), 4);
      expect(_count(live, 'if (freeTyreFee != null ||'), 2);
      expect(live.contains('.then(_keepCategoryRows)'), isTrue);
    });

    test('M10: Submit sends the typed remarks', () {
      expect(form.contains('storedRemarks'), isFalse);
      final submit = form.indexOf('mecoSubmitData(');
      final end = form.indexOf('matchingRows:', submit);
      final call = form.substring(submit, end).replaceAll(RegExp(r'\s+'), '');
      expect(call.contains('remarks:_model.textController19.text'), isTrue);
      expect(call.contains('driverRemarks'), isFalse);
    });

    test('M18: Option 1 / numbers message instead of a silent return', () {
      expect(form.contains('mecoNumberChoiceMessage('), isTrue);
      expect(
          RegExp(r'no1DropDownValue\s*==\s*null\)\s*\{\s*return;')
              .hasMatch(form),
          isFalse);
    });

    test('M20: text cased before every text-saving button', () {
      // P0, P2, P3, P4, P5 Save, Submit (P1 has no text fields).
      expect(_count(live, '_model.normalizeTextCase();'), 6);
    });

    test('M20: save-time case = each field\'s web formatter case', () {
      // Controller → field of MecoRegistrationModel.normalizeTextCase().
      const fields = {
        'fmsciLicenseTextController': MecoTextField.fmsciLicence,
        'addressLaneTextController': MecoTextField.addressLane,
        'streetLaneTextController': MecoTextField.streetLane,
        'cityTextTextController': MecoTextField.city,
        'stateTextFieldTextController': MecoTextField.state,
        'countryTextFieldTextController': MecoTextField.country,
        'emergencyTextFieldTextController': MecoTextField.emergencyName,
        'relationshipTextFieldTextController': MecoTextField.relationship,
        'entrantManagerTextController': MecoTextField.entrantManager,
        'entrantFmsciTextController': MecoTextField.entrantFmsci,
        'feeUTRTextFieldTextController': MecoTextField.entryFeeUtr,
        'textController18': MecoTextField.tyreFeeUtr,
        'textController19': MecoTextField.remarks,
      };
      final fieldStarts =
          RegExp(r'controller:\s*_model\s*\.(\w+)').allMatches(form).toList();
      final formatterCase = <String, List<String>>{};
      for (var i = 0; i < fieldStarts.length; i++) {
        final end = i + 1 < fieldStarts.length
            ? fieldStarts[i + 1].start
            : form.length;
        final segment = form.substring(fieldStarts[i].end, end);
        formatterCase[fieldStarts[i].group(1)!] = RegExp(
                r'toCapitalization\(\s*TextCapitalization\s*\.(\w+)')
            .allMatches(segment)
            .map((m) => m.group(1)!)
            .toList();
      }
      fields.forEach((controller, field) {
        expect(formatterCase[controller], [kMecoTextFieldCase[field]!.name],
            reason: controller);
      });
      // Fields without a web formatter get no save-time rule either.
      for (final entry in formatterCase.entries) {
        if (entry.value.isEmpty) {
          expect(fields.containsKey(entry.key), isFalse, reason: entry.key);
        }
      }
      expect(kMecoTextFieldCase.length, fields.length);
    });

    test('MD6: 2 Set Tyres via the case-insensitive helper', () {
      expect(form.contains('mecoShowsTwoTyreSets(widget.category)') ||
              RegExp(r'mecoShowsTwoTyreSets\(\s*widget\.category\)')
                  .hasMatch(form),
          isTrue);
      expect(form.contains("== 'JuniorMAX'") || form.contains("'SeniorMAX'"),
          isFalse);
    });

    test('M19: no bare SnackBars', () {
      expect(form.contains('showSnackBar'), isFalse);
      expect(form.contains('SnackBar('), isFalse);
    });
  });

  group('sheet', () {
    test('M4: category and team required before any query', () {
      final category = sheet.indexOf("'Please choose your entry category.'");
      final team = sheet.indexOf("'Please choose your team.'");
      final query = sheet.indexOf('EventRegistrationsTable().queryRows(');
      expect(category, greaterThan(0));
      expect(team, greaterThan(category));
      expect(query, greaterThan(team));
    });
    test('M2/M3: ids guarded, insert in try/catch, M19 no Alert dialogs', () {
      expect(sheet.contains('kRegistrationMissingIdMessage'), isTrue);
      expect(sheet.contains('kRegistrationSaveFailedMessage'), isTrue);
      expect(sheet.contains('mecoNewEntryData('), isTrue);
      expect(sheet.contains("Text('Alert !!')"), isFalse);
      expect(sheet.contains('Registration form Created'), isFalse);
    });
    test('M8: categories cached, query failure shows a message', () {
      expect(sheet.contains('future: _categoriesFuture()'), isTrue);
      expect(sheet.contains('snapshot.hasError'), isTrue);
    });
  });

  group('events list (M14)', () {
    test('MECO form only for Karting; unknown types get a message', () {
      final cont = list.indexOf("text: 'Continue Registration'");
      final start = list.lastIndexOf('onPressed: () async {', cont);
      final handler = list.substring(start, cont);
      expect(handler.contains("eventType == 'Karting_IAME'"), isTrue);
      expect(handler.contains("eventType == 'Racing'"), isTrue);
      expect(handler.contains("eventType == 'Karting'"), isTrue);
      expect(handler.contains('kEntryFormUnknownMessage'), isTrue);
      // No catch-all else that opens the MECO form; the MECO push sits under
      // the Karting branch (whitespace-independent, qa-reviewer 2026-12-05).
      expect(
          RegExp(r'\}\s*else\s*\{\s*context\.pushNamed\(\s*MecoRegistrationWidget')
              .hasMatch(handler),
          isFalse);
      expect(
          RegExp(r"eventType == 'Karting'\)\s*\{\s*context\.pushNamed\(\s*"
                  r'MecoRegistrationWidget')
              .hasMatch(handler),
          isTrue);
    });
  });
}
