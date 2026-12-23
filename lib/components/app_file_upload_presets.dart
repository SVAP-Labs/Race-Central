// Today's rules of the 6 live upload spots, as AppFileUpload presets (UP1,
// 2026-12-23). Values are copied from the current screens and pinned by
// test/unit/components/app_file_upload_presets_test.dart (which also checks
// the screens still use the same values). Odd values are kept on purpose
// (no functional change): see `.claude/memory/up1-upload-inventory.md` §4.
//
// Each spot is switched in its own step. Switched: P1 Edit Profile, P2 Create
// Profile, J1 JK ID proof, J2 JK insurance PDF, I1 IAME payment proof
// (2026-12-23). Not yet: S1.
//
// Approved exceptions (user 2026-12-23, J1/J2/I1 only): Remove button while
// the form is editable, and the replace notice when a file is already there.
// I1 also shows ONE picture (new upload, else the saved one).

import 'package:flutter/material.dart';

import '/components/app_file_upload.dart';

const _uploadingFile = 'Uploading file...';
const _ffSuccess = 'Success!';
const _ffFailure = 'Failed to upload data';
const _jkFailure = 'Upload failed. Please try again.';

/// Shown when the driver chooses a new file over an existing one (user
/// 2026-12-23). Old files are never deleted (replace only).
const kAppUploadReplaceNotice =
    'Your current file will be replaced by the new one.';

/// P1 — Edit Profile photo (`auth2_edit_profile_widget.dart`). Gallery only,
/// no compression, iOS asks Photos first, Firebase `users/{uid}/uploads`.
/// Exceptions show no message (as today).
const kEditProfilePhotoUpload = AppUploadSpec(
  id: 'P1',
  kind: AppFileKind.image,
  pick: AppPickRules(
    source: AppPickSource.gallery,
    checkMediaFormat: true,
    iosPrePermission: AppIosPrePermission.photos,
  ),
  target: FirebaseUploadTarget(),
  buttonLabel: 'Choose Photo',
  messages: AppUploadMessages(
    uploading: _uploadingFile,
    success: _ffSuccess,
    failure: _ffFailure,
  ),
  preview: AppUploadPreview(
    height: 100.0,
    circle: true,
    centered: true,
    emptyIcon: Icons.person,
  ),
);

/// P2 — Create Profile component photo (`edit_profile_auth2_widget.dart`):
/// identical rules to P1.
const kCreateProfilePhotoUpload = AppUploadSpec(
  id: 'P2',
  kind: AppFileKind.image,
  pick: AppPickRules(
    source: AppPickSource.gallery,
    checkMediaFormat: true,
    iosPrePermission: AppIosPrePermission.photos,
  ),
  target: FirebaseUploadTarget(),
  buttonLabel: 'Choose Photo',
  messages: AppUploadMessages(
    uploading: _uploadingFile,
    success: _ffSuccess,
    failure: _ffFailure,
  ),
  preview: AppUploadPreview(
    height: 100.0,
    circle: true,
    centered: true,
    emptyIcon: Icons.person,
  ),
);

/// J1 — JK ID proof (`j_k_registration_widget.dart`, page 2). Gallery +
/// Camera (Gallery only on web), quality 70, dimensions, Firebase
/// `users/{uid}/uploads`. Exceptions count as failures (J4). Pass the page's
/// `_runBusy` as `runAction`. Remove clears the form box only (the profile
/// keeps its proof until a new one is saved on Save & Next).
const kJkIdProofUpload = AppUploadSpec(
  id: 'J1',
  kind: AppFileKind.image,
  pick: AppPickRules(
    source: AppPickSource.galleryOrCamera,
    imageQuality: 70,
    includeDimensions: true,
    checkMediaFormat: true,
  ),
  target: FirebaseUploadTarget(),
  buttonLabel: 'Upload ID Proof (Only Image)',
  removeLabel: 'Remove ID Proof',
  messages: AppUploadMessages(
    uploading: _uploadingFile,
    success: 'ID proof uploaded.',
    failure: _jkFailure,
    exceptionIsFailure: true,
  ),
  preview: AppUploadPreview(height: 180.0, fit: BoxFit.contain),
  replaceNotice: kAppUploadReplaceNotice,
);

/// J2 — JK insurance PDF (page 4). File picker `['pdf']`, no format check,
/// Supabase `jk_bucket` / `05_insurance_pdfs`. '' and 'NA' mean no PDF (C6).
/// Remove only clears the value on screen (parent's `onRemove`). Pass
/// `_runBusy` as `runAction`.
const kJkInsurancePdfUpload = AppUploadSpec(
  id: 'J2',
  kind: AppFileKind.pdf,
  pick: AppPickRules(
    source: AppPickSource.files,
    allowedExtensions: ['pdf'],
  ),
  target: SupabaseUploadTarget(
    bucket: 'jk_bucket',
    folder: '05_insurance_pdfs',
  ),
  buttonLabel: 'Choose PDF',
  removeLabel: 'Remove PDF',
  messages: AppUploadMessages(
    uploading: _uploadingFile,
    success: 'Insurance PDF uploaded.',
    failure: _jkFailure,
    exceptionIsFailure: true,
  ),
  emptyValues: {'', 'NA'},
  preview: AppUploadPreview(pdfInlineHeight: 320.0),
  replaceNotice: kAppUploadReplaceNotice,
);

/// I1 — IAME payment screenshot (payment page). Gallery only, quality 53,
/// Supabase `iame_bucket` with the folder `iame_bucket/entry_documents`
/// (bucket name repeated, kept). Exceptions show no message (as today).
/// Remove clears the form only (model `removePaymentProof`): a new screenshot
/// is then required before Submit, while Save still keeps the saved link.
const kIamePaymentProofUpload = AppUploadSpec(
  id: 'I1',
  kind: AppFileKind.image,
  pick: AppPickRules(
    source: AppPickSource.gallery,
    imageQuality: 53,
    checkMediaFormat: true,
  ),
  target: SupabaseUploadTarget(
    bucket: 'iame_bucket',
    folder: 'iame_bucket/entry_documents',
  ),
  buttonLabel: 'Select',
  removeLabel: 'Remove',
  messages: AppUploadMessages(
    uploading: _uploadingFile,
    success: _ffSuccess,
    failure: _ffFailure,
  ),
  preview: AppUploadPreview(width: 200.0, height: 200.0),
  replaceNotice: kAppUploadReplaceNotice,
);

/// S1 — Engine seal ID-card photo (`engine_seal_page_widget.dart`). Deferred:
/// the pick only keeps the bytes (no message); the page uploads at Seal with
/// `uploadKeptFile(file, kEngineSealPhotoSaveTarget)`. Gallery + Camera
/// (Gallery only on web), max 1000x1000, quality 70; iOS asks Camera first.
const kEngineSealPhotoUpload = AppUploadSpec(
  id: 'S1',
  kind: AppFileKind.image,
  pick: AppPickRules(
    source: AppPickSource.galleryOrCamera,
    maxWidth: 1000.0,
    maxHeight: 1000.0,
    imageQuality: 70,
    checkMediaFormat: true,
    iosPrePermission: AppIosPrePermission.camera,
  ),
  target: null,
  buttonLabel: 'Choose Engine Photo',
  preview: AppUploadPreview(width: 200.0, height: 200.0),
);

/// Where the engine seal photo goes when Seal is pressed: Supabase
/// `sealImages` / `seals` (failure stops the Seal silently, as today).
const kEngineSealPhotoSaveTarget = SupabaseUploadTarget(
  bucket: 'sealImages',
  folder: 'seals',
);

/// All presets, in inventory order.
const kAppUploadPresets = <AppUploadSpec>[
  kEditProfilePhotoUpload,
  kCreateProfilePhotoUpload,
  kJkIdProofUpload,
  kJkInsurancePdfUpload,
  kIamePaymentProofUpload,
  kEngineSealPhotoUpload,
];
