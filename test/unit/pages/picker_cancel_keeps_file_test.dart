// B5 (approved 2026-11-27, done 2026-12-07): cancelling a file/image picker
// or dismissing the signature sheet keeps the previously chosen file.
// Pure helper + source checks on every driver/scrutineer picker (no backend).
// The pickers in `flutter_flow/upload_data.dart` return null on cancel, so a
// site is safe when its model file/URL is only assigned inside the
// `!= null` branch after a successful upload (length checks).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/scrutiny_form_helpers.dart'
    show signatureAfterSheet;

/// (file, model field holding the picked file / uploaded URL).
const _pickerSites = <(String, String)>[
  (
    'lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart',
    'uploadedFileUrl_uploadData8ss'
  ),
  (
    'lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart',
    'uploadedFileUrl_uploadData8edit'
  ),
  (
    'lib/pages/user_pages/iame_pages/iame_registration/iame_registration_widget.dart',
    'uploadedFileUrl_uploadDataTrans'
  ),
  (
    'lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart',
    'uploadedFileUrl_idProofUpload'
  ),
  (
    'lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart',
    'uploadedFileUrl_pdfUpload'
  ),
  (
    'lib/pages/scruitneer_pages/sealing_pages/engine_seal_page/engine_seal_page_widget.dart',
    'uploadedLocalFile_uploadDataIdCard'
  ),
];

const _engineSeal =
    'lib/pages/scruitneer_pages/sealing_pages/engine_seal_page/engine_seal_page_widget.dart';

final _pickerCall = RegExp(
    r'await\s+(selectMediaWithSourceBottomSheet|selectMedia|selectFiles)\(');

void main() {
  group('signatureAfterSheet (dismissed sheet keeps the signature)', () {
    test('null / empty / non-string result keeps the current signature', () {
      for (final returned in [null, '', 42]) {
        expect(signatureAfterSheet('https://x/old.png', returned),
            'https://x/old.png',
            reason: 'returned $returned');
      }
      expect(signatureAfterSheet(null, null), isNull);
    });

    test('a new signature replaces the current one', () {
      expect(signatureAfterSheet('https://x/old.png', 'https://x/new.png'),
          'https://x/new.png');
      expect(signatureAfterSheet(null, 'https://x/new.png'),
          'https://x/new.png');
    });
  });

  group('picker sites: the file is only replaced after a real pick', () {
    for (final (path, field) in _pickerSites) {
      test('$field in ${path.split('/').last}', () {
        final src = File(path).readAsStringSync();
        final assign = RegExp('_model\\s*\\.\\s*$field\\s*=(?!=)');
        final hits = assign.allMatches(src).toList();
        expect(hits, hasLength(1), reason: 'one assignment (success branch)');
        final at = hits.single.start;
        final call =
            _pickerCall.allMatches(src.substring(0, at)).lastOrNull;
        expect(call, isNotNull, reason: 'assignment follows a picker call');
        final between = src.substring(call!.start, at);
        expect(
            RegExp(r'(selectedMedia|selectedFiles)\s*!=\s*null')
                .hasMatch(between),
            isTrue,
            reason: 'cancel (null) skips the assignment');
        expect(RegExp(r'\.length\s*==').hasMatch(between), isTrue,
            reason: 'only a complete pick/upload replaces the file');
      });
    }
  });

  group('engine seal page signatures (B5)', () {
    final src = File(_engineSeal).readAsStringSync();

    for (final (field, returned) in [
      ('psRepSign', 'returnedSignatureCopy'),
      ('psScruitneerSignature', 'returnedScruitneerSignature'),
    ]) {
      test('$field keeps its value when the sheet is dismissed', () {
        final assign = RegExp(
            '_model\\.$field\\s*=\\s*signatureAfterSheet\\(\\s*_model\\s*\\.\\s*$field,\\s*_model\\s*\\.\\s*$returned\\)');
        expect(assign.hasMatch(src), isTrue);
        final direct =
            RegExp('_model\\.$field\\s*=\\s*_model\\s*\\.\\s*$returned');
        expect(direct.hasMatch(src), isFalse);
      });
    }
  });
}
