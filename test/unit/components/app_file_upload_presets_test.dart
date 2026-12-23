// UP1 (2026-12-23): each AppFileUpload preset equals the rules the live spot
// uses today. Two halves:
// 1. preset values (pure);
// 2. source pins: the screens still contain the same picker arguments,
//    bucket, folder, messages and labels (whitespace-insensitive).
// When a spot is switched to its preset (UP1 step 1+), replace that spot's
// source pin with a pin that the screen uses the preset (P1, P2, J1, J2, I1
// done 2026-12-23).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';

const _p1 = 'lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart';
const _p2 = 'lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart';
const _jk =
    'lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart';
const _iame =
    'lib/pages/user_pages/iame_pages/iame_registration/iame_registration_widget.dart';
const _seal =
    'lib/pages/scruitneer_pages/sealing_pages/engine_seal_page/engine_seal_page_widget.dart';

/// Source without whole-line `//` comments and with every whitespace
/// character removed.
String _squash(String path) => File(path)
    .readAsStringSync()
    .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '')
    .replaceAll(RegExp(r'\s+'), '');

/// Arguments of the call that starts at [anchor] (squashed), searched from
/// [from]; returns (args, index after the call).
(String, int) _callArgs(String src, String anchor, {int from = 0}) {
  final start = src.indexOf(anchor, from);
  expect(start, isNot(-1), reason: 'anchor $anchor not found');
  final open = start + anchor.length - 1;
  expect(src[open], '(');
  var depth = 0;
  for (var i = open; i < src.length; i++) {
    final c = src[i];
    if (c == '(') depth++;
    if (c == ')') {
      depth--;
      if (depth == 0) return (src.substring(open + 1, i), i + 1);
    }
  }
  fail('unbalanced call at $anchor');
}

/// Text between [from] and the next [until] (squashed source).
String _between(String src, int from, String until) {
  final end = src.indexOf(until, from);
  expect(end, isNot(-1), reason: '$until not found');
  return src.substring(from, end);
}

void main() {
  group('preset values', () {
    test('P1 / P2 profile photo', () {
      for (final s in [kEditProfilePhotoUpload, kCreateProfilePhotoUpload]) {
        expect(s.kind, AppFileKind.image);
        expect(s.pick.source, AppPickSource.gallery);
        expect(s.pick.imageQuality, isNull);
        expect(s.pick.maxWidth, isNull);
        expect(s.pick.maxHeight, isNull);
        expect(s.pick.includeDimensions, isFalse);
        expect(s.pick.checkMediaFormat, isTrue);
        expect(s.pick.iosPrePermission, AppIosPrePermission.photos);
        expect(s.target, isA<FirebaseUploadTarget>());
        expect(s.target!.folder, isNull); // users/{uid}/uploads
        expect(s.buttonLabel, 'Choose Photo');
        expect(s.removeLabel, isNull);
        expect(s.messages.uploading, 'Uploading file...');
        expect(s.messages.success, 'Success!');
        expect(s.messages.failure, 'Failed to upload data');
        expect(s.messages.exceptionIsFailure, isFalse);
        expect(s.preview.circle, isTrue);
      }
    });

    test('J1 JK ID proof', () {
      const s = kJkIdProofUpload;
      expect(s.kind, AppFileKind.image);
      expect(s.pick.source, AppPickSource.galleryOrCamera);
      expect(s.pick.imageQuality, 70);
      expect(s.pick.maxWidth, isNull);
      expect(s.pick.includeDimensions, isTrue);
      expect(s.pick.checkMediaFormat, isTrue);
      expect(s.pick.iosPrePermission, AppIosPrePermission.none);
      expect(s.target, isA<FirebaseUploadTarget>());
      expect(s.target!.folder, isNull);
      expect(s.buttonLabel, 'Upload ID Proof (Only Image)');
      expect(s.removeLabel, 'Remove ID Proof'); // approved 2026-12-23
      expect(s.replaceNotice, kAppUploadReplaceNotice);
      expect(s.messages.success, 'ID proof uploaded.');
      expect(s.messages.failure, 'Upload failed. Please try again.');
      expect(s.messages.exceptionIsFailure, isTrue);
      expect(s.emptyValues, {''});
      expect(s.preview.height, 180.0);
      expect(s.preview.fit, BoxFit.contain);
    });

    test('J2 JK insurance PDF', () {
      const s = kJkInsurancePdfUpload;
      expect(s.kind, AppFileKind.pdf);
      expect(s.pick.source, AppPickSource.files);
      expect(s.pick.allowedExtensions, ['pdf']);
      expect(s.pick.checkMediaFormat, isFalse);
      expect(s.pick.imageQuality, isNull);
      final t = s.target as SupabaseUploadTarget;
      expect(t.bucket, 'jk_bucket');
      expect(t.folder, '05_insurance_pdfs');
      expect(s.buttonLabel, 'Choose PDF');
      expect(s.removeLabel, 'Remove PDF');
      expect(s.replaceNotice, kAppUploadReplaceNotice);
      expect(s.messages.success, 'Insurance PDF uploaded.');
      expect(s.messages.failure, 'Upload failed. Please try again.');
      expect(s.messages.exceptionIsFailure, isTrue);
      expect(s.emptyValues, {'', 'NA'});
      expect(s.preview.pdfInlineHeight, 320.0);
    });

    test('I1 IAME payment proof', () {
      const s = kIamePaymentProofUpload;
      expect(s.kind, AppFileKind.image);
      expect(s.pick.source, AppPickSource.gallery);
      expect(s.pick.imageQuality, 53);
      expect(s.pick.includeDimensions, isFalse);
      expect(s.pick.checkMediaFormat, isTrue);
      expect(s.pick.iosPrePermission, AppIosPrePermission.none);
      final t = s.target as SupabaseUploadTarget;
      expect(t.bucket, 'iame_bucket');
      expect(t.folder, 'iame_bucket/entry_documents');
      expect(s.buttonLabel, 'Select');
      expect(s.removeLabel, 'Remove'); // approved 2026-12-23
      expect(s.replaceNotice, kAppUploadReplaceNotice);
      expect(s.messages.success, 'Success!');
      expect(s.messages.failure, 'Failed to upload data');
      expect(s.messages.exceptionIsFailure, isFalse);
    });

    test('S1 engine seal photo (deferred)', () {
      const s = kEngineSealPhotoUpload;
      expect(s.isDeferred, isTrue);
      expect(s.pick.source, AppPickSource.galleryOrCamera);
      expect(s.pick.maxWidth, 1000.0);
      expect(s.pick.maxHeight, 1000.0);
      expect(s.pick.imageQuality, 70);
      expect(s.pick.includeDimensions, isFalse);
      expect(s.pick.checkMediaFormat, isTrue);
      expect(s.pick.iosPrePermission, AppIosPrePermission.camera);
      expect(s.buttonLabel, 'Choose Engine Photo');
      expect(s.messages.success, isNull);
      expect(s.messages.failure, isNull);
      expect(kEngineSealPhotoSaveTarget.bucket, 'sealImages');
      expect(kEngineSealPhotoSaveTarget.folder, 'seals');
    });

    test('all six presets, unique ids', () {
      expect(kAppUploadPresets.map((s) => s.id),
          ['P1', 'P2', 'J1', 'J2', 'I1', 'S1']);
    });
  });

  group('source pins (screens still use these values)', () {
    // P1 / P2 switched to their presets (UP1 step 1+2, 2026-12-23).
    for (final (id, path, preset, field) in [
      ('P1', _p1, 'kEditProfilePhotoUpload', 'uploadedFileUrl_uploadData8ss'),
      ('P2', _p2, 'kCreateProfilePhotoUpload',
          'uploadedFileUrl_uploadData8edit'),
    ]) {
      test('$id profile photo uses its preset', () {
        final src = _squash(path);
        expect('AppFileUpload('.allMatches(src), hasLength(1));
        final (args, _) = _callArgs(src, 'AppFileUpload(');
        expect(args, startsWith('spec:$preset,'));
        // Shown: new upload, else the stored photo (same rule as Save).
        expect(args,
            contains("url:_model.$field!=''?_model.$field:currentUserPhoto,"));
        expect(args, contains('onUploaded:(url,file){'));
        expect(args, contains('_model.$field=url;'));
        // Profile photo: no Remove, no lock.
        expect(args, isNot(contains('onRemove')));
        expect(args, isNot(contains('locked')));
        // The old inline picker / upload block is gone.
        for (final old in [
          'selectMedia(',
          'uploadData(',
          'showUploadMessage(',
          'validateFileFormat(',
          'requestPermission(',
          'CachedNetworkImage(',
        ]) {
          expect(src, isNot(contains(old)), reason: old);
        }
      });
    }

    // J1 / J2 switched to their presets (UP1 step 3+4, 2026-12-23).
    for (final (id, preset, url, field, local, shake) in [
      ('J1', 'kJkIdProofUpload', 'psIdProofUrl',
          'uploadedFileUrl_idProofUpload', 'uploadedLocalFile_idProofUpload',
          '_idProofShakeKey'),
      ('J2', 'kJkInsurancePdfUpload', 'psPdfUrl', 'uploadedFileUrl_pdfUpload',
          'uploadedLocalFile_pdfUpload', '_insurancePdfShakeKey'),
    ]) {
      test('$id JK uses its preset', () {
        final src = _squash(_jk);
        final anchor = 'AppFileUpload(spec:$preset,';
        expect(anchor.allMatches(src), hasLength(1));
        final (args, _) = _callArgs(src, 'AppFileUpload(',
            from: src.indexOf(anchor));
        expect(
            args,
            "spec:$preset,url:_model.$url,locked:locked,"
            'accentColor:kJkTitleMustard,shakeKey:$shake,runAction:_runBusy,'
            'onUploaded:(url,file){safeSetState((){'
            '_model.$local=file;_model.$field=url;_model.$url=_model.$field;});},'
            // J1 Remove is ignored while the page is busy (Save & Next re-reads
            // psIdProofUrl after an await); J2 Remove unguarded as in HEAD.
            "onRemove:(){${id == 'J1' ? 'if(_model.isBusy)return;' : ''}"
            "_model.$url='';safeSetState((){});},");
      });
    }

    test('JK: the old inline picker / upload blocks are gone', () {
      final src = _squash(_jk);
      expect('AppFileUpload('.allMatches(src), hasLength(2));
      for (final old in [
        'selectMediaWithSourceBottomSheet(',
        'selectMedia(',
        'selectFiles(',
        'uploadData(',
        'uploadSupabaseStorageFiles(',
        'showUploadMessage(',
        'validateFileFormat(',
        'CachedNetworkImage(',
        'FlutterFlowPdfViewer(',
        "'UploadIDProof(OnlyImage)'",
        "'ChoosePDF'",
        "'RemovePDF'",
      ]) {
        expect(src, isNot(contains(old)), reason: old);
      }
      // '' and 'NA' still mean no PDF for Submit.
      expect(src, contains("returnurl.isNotEmpty&&url!='NA';"));
    });

    // I1 switched to its preset (UP1 step 5, 2026-12-23). Storage path,
    // picker values and texts are pinned on the preset above and in
    // test/unit/pages/iame_upload_spot_test.dart.
    test('I1 IAME uses its preset', () {
      final src = _squash(_iame);
      const anchor = 'AppFileUpload(spec:kIamePaymentProofUpload,';
      expect(anchor.allMatches(src), hasLength(1));
      expect('AppFileUpload('.allMatches(src), hasLength(1));
      final (args, _) =
          _callArgs(src, 'AppFileUpload(', from: src.indexOf(anchor));
      expect(args, contains('locked:locked,'));
      expect(args, contains('_model.uploadedFileUrl_uploadDataTrans=url;'));
      // The old inline picker / upload block is gone.
      for (final old in [
        'selectMedia(',
        'uploadSupabaseStorageFiles(',
        'showUploadMessage(',
        'validateFileFormat(',
        "'iame_bucket/entry_documents'",
      ]) {
        expect(src, isNot(contains(old)), reason: old);
      }
    });

    test('S1 engine seal photo', () {
      final src = _squash(_seal);
      final anchor = 'awaitselectMediaWithSourceBottomSheet(';
      final (args, end) = _callArgs(src, anchor);
      expect(args,
          'context:context,maxWidth:1000.00,maxHeight:1000.00,imageQuality:70,allowPhoto:true,');
      final before = src.substring(0, src.indexOf(anchor));
      expect(
          before.endsWith(
              'if(isiOS){awaitrequestPermission(cameraPermission);}finalselectedMedia='),
          isTrue);
      final handler = _between(src, end, "'ChooseEnginePhoto'");
      expect(handler, contains('validateFileFormat('));
      expect(handler, isNot(contains('uploadSupabaseStorageFiles')));
      expect(handler, isNot(contains('showUploadMessage')));
      // Uploaded at Seal.
      expect(src, contains("storageFolderPath:'seals',"));
      expect(src, contains("bucketName:'sealImages',"));
    });
  });
}
