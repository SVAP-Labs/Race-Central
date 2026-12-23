// UP1 step 3+4 (2026-12-23): what the JK entry form does with its two upload
// spots, J1 ID proof and J2 insurance PDF, around the upload block itself.
// Written BEFORE the switch to AppFileUpload and unchanged after it: the
// required checks, messages, database writes, the lock rule and the storage
// paths must stay the same (user: no functional change, no path change).
// Source checks on whitespace-squashed code (the screen calls Supabase /
// Firestore directly, so it can't be widget-tested without a backend).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/firebase_storage/storage.dart'
    as firebase_storage;
import 'package:race_central/backend/supabase/storage/storage.dart'
    as supabase_storage;
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';

const _jk =
    'lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart';
const _uploadData = 'lib/flutter_flow/upload_data.dart';

/// Source without `//` line comments and with all whitespace removed.
String _squash(String path) => File(path)
    .readAsStringSync()
    .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '')
    .replaceAll(RegExp(r'\s+'), '');

/// Right-hand sides of every `_model.<field> = ...;` (squashed source).
Set<String> _assignedValues(String src, String field) {
  final hits = RegExp('_model\\.$field=(?!=)([^;]*);').allMatches(src);
  return {for (final m in hits) m.group(1)!};
}

/// Saved link as page 0 reloads it ('NA' when none).
const _savedLink =
    "valueOrDefault<String>(jKRegistrationEventRegistrationsRow?.attachmentLink,'NA',)";

int _count(String src, String needle) => needle.allMatches(src).length;

void main() {
  final src = _squash(_jk);

  group('storage targets (no path change)', () {
    test('J1 ID proof: Firebase uploadData, users/{uid}/uploads/{ts}.{ext}',
        () {
      final t = kJkIdProofUpload.target as FirebaseUploadTarget;
      expect(t.folder, isNull); // picker default prefix
      expect(t.uploadFn == firebase_storage.uploadData, isTrue);
      expect(kJkIdProofUpload.pick.source, AppPickSource.galleryOrCamera);
      expect(kJkIdProofUpload.pick.imageQuality, 70);
      expect(kJkIdProofUpload.pick.includeDimensions, isTrue);
      expect(kJkIdProofUpload.pick.maxWidth, isNull);
      expect(kJkIdProofUpload.pick.maxHeight, isNull);
    });

    test('J2 insurance PDF: Supabase jk_bucket, 05_insurance_pdfs/{ts}.pdf',
        () {
      final t = kJkInsurancePdfUpload.target as SupabaseUploadTarget;
      expect(t.bucket, 'jk_bucket');
      expect(t.folder, '05_insurance_pdfs');
      expect(t.uploadFn == supabase_storage.uploadSupabaseStorageFile, isTrue);
      expect(kJkInsurancePdfUpload.pick.source, AppPickSource.files);
      expect(kJkInsurancePdfUpload.pick.allowedExtensions, ['pdf']);
    });

    test('picker path rule: <prefix ?? users/{uid}/uploads>/{microseconds}.{ext}',
        () {
      final up = _squash(_uploadData);
      expect(up, contains("'users/\$currentUserUid/uploads'"));
      expect(up, contains('pathPrefix??=_firebasePathPrefix();'));
      expect(up, contains('finaltimestamp=DateTime.now().microsecondsSinceEpoch;'));
      expect(up, contains("return'\$pathPrefix/\$timestamp\$indexStr.\$ext';"));
      // Single file pick: no index suffix.
      expect(up,
          contains('finalstoragePath=_getStoragePath(storageFolderPath,file.name,false);'));
    });
  });

  group('J1 ID proof', () {
    test('preloaded once from the profile', () {
      expect(_count(src, "valueOrDefault(currentUserDocument?.userIdProof,'')"),
          1);
      expect(
          src,
          contains(
              "_model.psIdProofUrl=valueOrDefault(currentUserDocument?.userIdProof,'');"));
    });

    test('only set from the profile, a successful upload, or cleared', () {
      expect(
          _assignedValues(src, 'psIdProofUrl').difference({
            "valueOrDefault(currentUserDocument?.userIdProof,'')",
            '_model.uploadedFileUrl_idProofUpload',
            "''",
          }),
          isEmpty);
    });

    test('page-2 Save & Next: empty/removed -> message + shake, no writes', () {
      const gate = "if(_model.psIdProofUrl!=null&&_model.psIdProofUrl!=''){";
      expect(_count(src, gate), 1);
      final g = src.indexOf(gate);
      final refusal = src.indexOf(
          "}else{showAppMessage(context,'PleaseuploadyourIDproof.');revealFirstProblem(_idProofShakeKey);}",
          g);
      expect(refusal, greaterThan(g));
      // Both writes carry the URL and sit inside the gate.
      for (final write in [
        'userIdProof:_model.psIdProofUrl,',
        "'idproof_imageurl':_model.psIdProofUrl,",
      ]) {
        expect(_count(src, write), 1, reason: write);
        final at = src.indexOf(write);
        expect(at > g && at < refusal, isTrue, reason: write);
      }
      expect(_count(src, 'userIdProof:'), 1);
      expect(_count(src, "'idproof_imageurl'"), 1);
      // Same Save & Next: inside the busy guard.
      expect(src.substring(g - 200, g), contains('onPressed:()=>_runBusy(()async{'));
    });
  });

  group('J2 insurance PDF', () {
    test('only set from the saved row, a successful upload, or cleared', () {
      expect(
          _assignedValues(src, 'psPdfUrl').difference({
            '_model.uploadedFileUrl_pdfUpload',
            "''",
            _savedLink,
          }),
          isEmpty);
      // Kept quirk: page 0 Next / Save & Next reload the saved link (all
      // categories), so Remove + back to page 0 + Next restores it.
      expect(_count(src, '_model.psPdfUrl=$_savedLink;'), 2);
    });

    test("'' and 'NA' mean no PDF", () {
      expect(src, contains("finalurl=_model.psPdfUrl??'';returnurl.isNotEmpty&&url!='NA';"));
    });

    test("Save writes attachmentLink only when not '' (NA passes), then Saved.",
        () {
      const gate = "if(_model.psPdfUrl!=null&&_model.psPdfUrl!=''){if(!_canWrite(";
      expect(_count(src, gate), 1);
      final g = src.indexOf(gate);
      final body = src.substring(g, src.indexOf("text:'Save',", g));
      expect(body,
          contains("awaitEventRegistrationsTable().update(data:{'attachmentLink':_model.psPdfUrl,},"));
      expect(body,
          contains("showAppMessage(context,'Saved.',type:AppMessageType.success);_insuranceSaveTick.show();}}),"));
    });

    test('Submit needs a PDF, else message + shake; writes after confirm', () {
      const gate = 'onPressed:()=>_runBusy(()async{if(_hasPdf){';
      expect(_count(src, gate), 1);
      final g = src.indexOf(gate);
      final end = src.indexOf("text:'Submit',", g);
      final body = src.substring(g, end);
      expect(body, contains('if(confirmDialogResponse){'));
      expect(
          body,
          contains(
              "data:{'status':'submitted','registered_at':supaSerialize<DateTime>(getCurrentTimestamp.toUtc()),'attachmentLink':_model.psPdfUrl,},"));
      expect(
          body,
          endsWith(
              "}else{showAppMessage(context,'PleaseuploadtheinsurancePDFbeforesubmitting.');revealFirstProblem(_insurancePdfShakeKey);}}),"));
      expect(_count(src, "'attachmentLink':"), 2);
    });
  });

  test('lock rule unchanged: isReadOnly or status != pending_submission', () {
    expect(
        src,
        contains(
            'finallocked=widget.isReadOnly||registrationFormLocked(jKRegistrationEventRegistrationsRow?.status);'));
  });

  test('no storage delete anywhere on the JK form (replace only)', () {
    for (final call in ['deleteSupabaseFileFromPublicUrl', '.remove([', 'delete()']) {
      expect(src, isNot(contains(call)), reason: call);
    }
  });

  test('J1 Remove is ignored while the page is busy (Save & Next running)',
      () {
    final src = File(
            'lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart')
        .readAsStringSync()
        .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '')
        .replaceAll(RegExp(r'\s+'), '');
    expect(
        src,
        contains("onRemove:(){if(_model.isBusy)return;_model.psIdProofUrl='';"));
  });
}
