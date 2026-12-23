// UP1 step 1+2 (2026-12-23): profile photo on Edit Profile (P1) and Create
// Profile (P2). Pins what Save does with the photo, the "photo required"
// gate + message and the role writes, so switching the photo block to the
// shared AppFileUpload cannot change them. Written BEFORE the switch and run
// unchanged after it. Source checks only (no Firebase / Supabase).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/authentication/auth_2_edit_profile/auth2_edit_profile_model.dart';
import 'package:race_central/authentication/edit_profile_auth_2/edit_profile_auth2_model.dart';

const _p1 = 'lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart';
const _p2 = 'lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart';

/// Source with every whitespace character removed.
String _squash(String path) =>
    File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), '');

int _count(String src, String needle) => needle.allMatches(src).length;

void main() {
  for (final (id, path, field) in [
    ('P1', _p1, 'uploadedFileUrl_uploadData8ss'),
    ('P2', _p2, 'uploadedFileUrl_uploadData8edit'),
  ]) {
    group('$id profile photo save', () {
      final src = _squash(path);

      test('Save needs a new upload or the stored photo', () {
        expect(
            src,
            contains("if(((_model.$field!='')||(currentUserPhoto!=''))&&"
                '((_model.datePicked!=null)||'
                '(currentUserDocument?.dateOfBirth!=null))&&'));
        expect(
            _count(src,
                "'ProfilePhoto/DOB/BloodGroup/GenderMissing!!',type:AppMessageType.error"),
            1);
      });

      test('Firestore photo_url = new upload, else the stored photo', () {
        expect(_count(src, 'photoUrl:'), 1);
        expect(
            src,
            contains(
                "photoUrl:_model.$field!=''?_model.$field:currentUserPhoto,"));
        // Only via createUsersRecordData; never a raw map key or app_users.
        expect(src, isNot(contains("'photo_url'")));
      });

      test('the uploaded URL is set in one place only and never cleared', () {
        expect(RegExp('_model\\.$field=(?!=)').allMatches(src), hasLength(1));
        expect(src, isNot(contains("_model.$field='';")));
        expect(src, isNot(contains("_model.$field=null")));
      });

      test('no storage deletes on this screen', () {
        expect(src, isNot(contains('deleteSupabaseFile')));
        expect(src, isNot(contains('refFromURL')));
      });
    });
  }

  test('P1 Edit Profile writes no role (CLAUDE.md rule 4)', () {
    final src = _squash(_p1);
    expect(src, isNot(contains("'role':")));
    expect(src, isNot(contains('role:')));
  });

  test('P2 Create Profile keeps the existing role, Driver only if none (R7)',
      () {
    final src = _squash(_p2);
    expect(src,
        contains('finalroleToSave=currentUserDocument?.role??UserRole.Driver;'));
    expect(src, contains("'role':roleToSave.name,"));
    expect(src, contains('role:roleToSave,'));
    expect(_count(src, "'role':"), 1);
  });

  test('models start with no uploaded photo', () {
    expect(Auth2EditProfileModel().uploadedFileUrl_uploadData8ss, '');
    expect(EditProfileAuth2Model().uploadedFileUrl_uploadData8edit, '');
  });
}
