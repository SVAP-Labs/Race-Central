# UP1 — upload inventory + shared component proposal (2026-12-23)

Step 1 of UP1 (tasks.md). Read-only inventory by flutter-dev; no app code changed. Line numbers are as of
2026-12-23 (branch `migration_to_flutter`, after f19fcc5).

## 1. Shared plumbing today

| File | What |
|---|---|
| `lib/flutter_flow/upload_data.dart` | `selectMediaWithSourceBottomSheet` (FF bottom sheet; Camera row hidden on web via `kIsWeb`; hard-coded Roboto/colours), `selectMedia` (image_picker; calls `requestPhotoAccessBeforeGalleryOnIOS` for gallery), `selectFiles`/`selectFile` (file_picker, `withData: true`), `selectedFilesFromUploadedFiles` (FFUploadedFile → SelectedFile for deferred upload), `validateFileFormat` (allowed = `image/png`, `image/jpeg`, `image/gif`, `video/mp4`; bare SnackBar), `showUploadMessage` (bare SnackBar, "Uploading file..." with 1-day duration), `_getStoragePath` = `<prefix ?? users/{uid}/uploads>/<microsecondsSinceEpoch>[_i].<ext>`. All pickers return null on cancel. |
| `lib/backend/firebase_storage/storage.dart` | `uploadData(path, bytes)` (Firebase Storage `putData`, contentType from `mime(path)`, returns download URL or null; throws on network error), `uploadDataOrNull` (30 s timeout, never throws; signatures only) |
| `lib/backend/supabase/storage/storage.dart` | `uploadSupabaseStorageFiles/File(bucketName, selectedFile)` (`uploadBinary`, `contentType: null`, returns public URL; throws on error), `deleteSupabaseFileFromPublicUrl` (UNUSED) |
| `lib/flutter_flow/permissions_util.dart` | `requestPhotoAccessBeforeGalleryOnIOS` (iOS only, only while status == denied/not asked; never blocks), `requestPermission`, `cameraPermission`, `photoLibraryPermission` |
| `lib/flutter_flow/uploaded_file.dart` | `FFUploadedFile` (name, bytes, height, width, blurHash, originalFilename) |
| `lib/flutter_flow/flutter_flow_pdf_viewer.dart` | `FlutterFlowPdfViewer(networkPath | fileBytes | assetPath)`; catches load errors → `kPdfLoadFailedMessage` |
| `lib/flutter_flow/flutter_flow_expanded_image_view.dart` | full-screen image view |
| `lib/pages/scruitneer_pages/sealing_pages/components/preview_uploaded_file/` | `PreviewUploadedFileWidget(inputImageFile: FFUploadedFile)` — image preview + close (engine seal only) |
| `lib/flutter_flow/custom_functions.dart` | `isPDF(FFUploadedFile)` (l.90), `isUrlPDF(String?)` (l.96) |
| Platform | iOS Info.plist has `NSCameraUsageDescription` + `NSPhotoLibraryUsageDescription`; Android manifest CAMERA + READ_EXTERNAL_STORAGE (maxSdk 32), READ_MEDIA_* removed. Packages: image_picker 1.2.4, file_picker 10.3.10, firebase_storage 13.6.1. |
| Pin test | `test/unit/pages/picker_cancel_keeps_file_test.dart` (B5): source checks that each site's model field is only assigned after a successful upload; lists the 6 live sites below by model field name. |

## 2. Live upload spots (6)

| # | file:line (picker) | Screen / user | Field | Types | Source | Compression | Storage target | Stored in | Required |
|---|---|---|---|---|---|---|---|---|---|
| P1 | `lib/authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart:412` (upload 448, save 1936/1991) | Edit Profile page — Driver + Scrutineer | Profile photo | png/jpeg/gif (+mp4 allowed by validator) | Gallery only (`selectMedia`, all platforms) | none | Firebase Storage `users/{uid}/uploads/{ts}.{ext}` via `uploadData` | Firestore `users.photo_url` only (not app_users) | Yes: Save refused "Profile Photo / DOB / Blood Group / Gender Missing !!" unless new URL or existing `currentUserPhoto` |
| P2 | `lib/authentication/edit_profile_auth_2/edit_profile_auth2_widget.dart:329` (upload 361, save 1565/1627) | Create Profile component (first-time profile, inside Auth2CreateProfile) — any new user | Profile photo | same as P1 | Gallery only | none | same as P1 | Firestore `users.photo_url` | Yes (same gate) |
| J1 | `lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart:5180` (upload 5233, preload 131, save 9826 + 9899, gate 9697/9954) | JK entry form page 2 (driver) — Driver | ID proof (Aadhaar/Passport/DL) | image only (png/jpeg/gif) | Bottom sheet: Gallery + Camera on mobile, Gallery only on web | `imageQuality: 70`, `includeDimensions` | Firebase Storage `users/{uid}/uploads/{ts}.{ext}` (kept per decision; F1 migration deferred) | Firestore `users.user_id_proof` + Supabase `app_users.idproof_imageurl` (on page-2 Save & Next) | Yes: "Please upload your ID proof." + shake on Save & Next |
| J2 | same file `:11541` (upload 11576, remove 11665, save 11857, submit 12096) | JK entry form page 4 — Driver | High-risk insurance PDF (min 10 lakhs) | PDF only (`allowedExtensions: ['pdf']`) | File picker | none, no size limit | Supabase bucket `jk_bucket`, object `05_insurance_pdfs/{ts}.pdf` | `event_registrations.attachmentLink` (Save + Submit) | Yes on Submit: "Please upload the insurance PDF before submitting." + shake |
| I1 | `lib/pages/user_pages/iame_pages/iame_registration/iame_registration_widget.dart:9455` (upload 9491, save 9863/10158, gate 10071) | IAME entry form, payment page — Driver | Payment transaction screenshot | image only | Gallery only (`selectMedia`) | `imageQuality: 53` | Supabase bucket `iame_bucket`, object `iame_bucket/entry_documents/{ts}.{ext}` (bucket name repeated inside the path) | `event_registrations.attachmentLink` (new URL, else existing row value) | Yes on Submit (user 2026-11-29): "Please upload the payment screenshot before submitting." + shake |
| S1 | `lib/pages/scruitneer_pages/sealing_pages/engine_seal_page/engine_seal_page_widget.dart:3388` (preview 3186/3244, upload at Seal 4793-4800, write 4850) | Engine seal page — Scrutineer | Engine identity-card photo | image only | Bottom sheet: Gallery + Camera on mobile, Gallery only on web | `maxWidth/maxHeight 1000`, `imageQuality 70` | Supabase bucket `sealImages`, object `seals/{ts}.{ext}` — DEFERRED: picked bytes kept in memory, uploaded only when Seal is pressed | `sealing.sealPhoto` (read back by karting_sealing → SealListWidget `cIDCard`) | Yes: `engineSealMissingItems(... idCardPhotoPresent)` → "Sign Missing !!" dialog + shake |

### Behaviour per spot today

| # | Preview | Replace | Remove | Cancel picker | Upload feedback / errors | iOS permission |
|---|---|---|---|---|---|---|
| P1 | Circle: stored photo (person icon when none) with an overlay `CachedNetworkImage(new URL ?: currentUserPhoto)` | pick again → new URL | none | keeps previous (B5) | `showUploadMessage` SnackBars "Uploading file..." / "Success!" / "Failed to upload data"; upload exception not caught (no message) | explicit `requestPermission(photoLibraryPermission)` when `isiOS`, then `selectMedia` asks again via the helper (no-op once answered) |
| P2 | Same stack, but overlay is `CachedNetworkImage(new URL)` even when '' | same | none | keeps previous | same SnackBars, no catch | same as P1 |
| J1 | 180 px `CachedNetworkImage` (contain) when URL set | button "Upload ID Proof (Only Image)" again | none | keeps previous (J8) | "Uploading file..." SnackBar, then `showAppMessage` "ID proof uploaded." / "Upload failed. Please try again."; exceptions caught (J4); `_runBusy` double-tap guard | via `selectMedia` helper (gallery only); camera relies on the OS prompt |
| J2 | Inline `FlutterFlowPdfViewer` 320 px when `_hasPdf` ('' and 'NA' = none) | "Choose PDF" again | "Remove PDF" → `psPdfUrl = ''` locally only (no storage delete; Save skips the write when empty, so the stored link stays) | keeps previous | as J1, "Insurance PDF uploaded." | n/a (file picker) |
| I1 | Two images: stored `attachmentLink` (200x200, label "Uploaded Transcation Image") AND the new upload below the button | "Select" again | none | keeps previous | `showUploadMessage` "Success!" / "Failed to upload data"; upload exception not caught | via `selectMedia` helper |
| S1 | 200x200 memory image; tap → dialog with `PreviewUploadedFileWidget` | "Choose Engine Photo" again | none | keeps previous | none at pick (local only); at Seal: no message on upload failure (silent `return`), exception not caught | explicit `requestPermission(cameraPermission)` when `isiOS` BEFORE the source sheet (camera prompt even if Gallery is then chosen) + helper for gallery |

Lock/view-only: J1/J2 buttons hidden when `locked` (J6); I1 "Select" row hidden when `locked` (IA1). P1/P2/S1 have no lock.

## 3. Not upload spots (checked)
- MECO form + sheet, generic registration, all 8 driver/vehicle scrutiny forms, weighment, seal summary, tyre lots: no file/image picking. Scrutiny forms only DISPLAY signature images.
- Signatures (adjacent, drawn not picked): `sealing_pages/components/signature_component/signature_component_widget.dart:180` → `uploadDataOrNull(getSignatureStoragePath())` = Firebase `users/{uid}/uploads/signature_{ts}.png`; used by engine seal, karting sealing, scrutiny forms. Keep out of UP1 (own component, B5 `signatureAfterSheet`).
- Tyre scan (`tyre_lots_page/tyre_scan_dialog.dart`) uses the camera for barcodes (mobile_scanner), no upload.
- `lib/flutter_flow/flutter_flow_web_view.dart:108` Android WebView `<input type=file>` chooser (FilePicker) — not an app upload.
- Display-only: `user_profile_page`, `auth_2_profile` (photo), `custom_code/actions/preview_button.dart` (JK preview: "Uploaded"/"Not uploaded"), karting_sealing (sealPhoto).
- DEAD: `lib/pages/user_pages/iame_pages/upload_document/upload_document_widget.dart` — never instantiated. Multi image/PDF picker (any type) → `iame_bucket` `iame_bucket/entry_documents/{ts}_{i}.ext`; bug: cancel hits `firstOrNull!` (l.141-146) → null crash. Only place with image+PDF preview logic.
- Legacy `s_o_m_pages` / `admin_pages`: no picker/upload calls.

## 4. Quirks / bugs found
1. Type rules differ and are odd: `validateFileFormat` accepts mp4 and gif but rejects webp/heic; the PDF spot has no validation besides the picker filter.
2. No size limits anywhere; compression differs per spot (none / 70 / 53 / 1000px+70). PDFs unbounded.
3. Upload-now (P1, P2, J1, J2, I1) vs upload-at-save (S1). Upload-now leaves orphan files when the user replaces or leaves without saving; nothing is ever deleted (`deleteSupabaseFileFromPublicUrl` unused).
4. Error handling uneven: J1/J2 catch + styled message; P1/P2/I1 let exceptions escape (SnackBar hidden, no message); S1 at Seal fails silently. Bare FF SnackBars ("Success!") break the styled-messages rule.
5. J2 "Remove PDF" is local only; Save with no PDF does nothing (no message) and the DB keeps the old link.
6. I1 shows two previews (stored + new) instead of one current file; object path repeats the bucket name (`iame_bucket/iame_bucket/entry_documents/...` as full storage path).
7. P2 overlay loads `CachedNetworkImage('')` when nothing was uploaded (likely shows an error widget over the person icon — verify in app); P1 same when no photo at all.
8. P1/P2 are near-duplicate code; all 6 sites duplicate the same ~80-line FF upload block.
9. iOS prompts inconsistent: P1/P2 explicit Photos request + helper; S1 asks Camera before the source is chosen. iOS HEIC from the gallery without compression args (P1/P2) may fail `validateFileFormat` — to verify on an iPhone.
10. Web: camera option hidden in the source sheet (fine); P1/P2/I1 never offer camera on mobile either.
11. S1 does not preload an existing `sealPhoto` when the page is reopened.
12. `selectMediaWithSourceBottomSheet` uses hard-coded Roboto + colours (design-system violation).

## 5. Proposed shared component (not built)

**Service** `lib/components/app_file_upload/app_upload_service.dart` (pure where possible):
```dart
enum AppFileKind { image, pdf, imageOrPdf }
enum AppFileSource { camera, gallery, files }
abstract class UploadTarget { Future<String?> upload(SelectedFile f); }   // pluggable
  // FirebaseUploadTarget()               -> uploadData, path users/{uid}/uploads (P1, P2, J1)
  // SupabaseUploadTarget(bucket, folder) -> uploadSupabaseStorageFile (J2 jk_bucket/05_insurance_pdfs,
  //                                          I1 iame_bucket/'iame_bucket/entry_documents', S1 sealImages/seals)
class AppPickRules { kind; sources; imageQuality; maxWidth; maxHeight; maxBytes; }
Future<SelectedFile?> pickAppFile(context, AppPickRules)   // wraps upload_data.dart pickers; null = cancel
Future<AppUploadResult> uploadAppFile(SelectedFile, UploadTarget, {timeout}) // never throws: ok(url)/failed
```
**Widget** `AppFileUpload(label, helperText, rules, target?, url, localFile, onUploaded(url, file),
onRemoved?, locked, required, shakeKey)` — `target == null` = deferred mode (S1): only picks, parent uploads
at save via `uploadAppFile`.

States: empty (dashed AppCard + "Upload" button + allowed types/size hint) → picking → uploading (inline
progress; determinate for Firebase `UploadTask.snapshotEvents`, indeterminate for Supabase) → uploaded image
(thumb, tap → `FlutterFlowExpandedImageView`) / uploaded PDF (tile with file name + "View" → sheet with
`FlutterFlowPdfViewer`) → error (styled `showAppMessage`, previous file kept, Retry) → locked (view only,
no buttons). Cancel at any point keeps the previous value (B5).

Reuses: upload_data.dart pickers + `_getStoragePath` naming, `requestPhotoAccessBeforeGalleryOnIOS`,
`uploadData`/`uploadDataOrNull` pattern, `uploadSupabaseStorageFile`, `FlutterFlowPdfViewer`,
`FlutterFlowExpandedImageView`, `isUrlPDF`/`isPDF`, `getCORSProxyUrl` + `CachedNetworkImage`,
`showAppMessage`, `AppShakeTarget`/`revealFirstProblem`, `AppCard`, theme tokens. Source sheet restyled by
ui-designer (replaces the FF Roboto sheet only inside the component; old helper kept for other callers).

## 6. Migration order (one spot per step; each: flutter-dev → rep verifies → qa-reviewer)
0. Build service + widget + unit/widget tests with a fake `UploadTarget`; no screen switched. ui-designer
   owns the look. Optionally delete dead `upload_document` (needs user OK).
1. P1 Edit Profile photo — no championship rep; qa. Simplest (gallery, Firebase, one Firestore field).
2. P2 Create Profile photo — same; check new-signup flow (R7 role rules untouched).
3. J2 JK insurance PDF — jk-championship briefs/verifies (PDF tile, Remove semantics, lock J6).
4. J1 JK ID proof — jk-championship; Firebase target unchanged; both writes (Firestore + app_users) unchanged.
5. I1 IAME payment proof — iame-championship; keep `attachmentLink` fallback to the stored value; lock IA1.
6. S1 Engine seal ID-card photo — scrutineer verifies; deferred mode; `engineSealMissingItems` unchanged.
   Last because it runs at live events and uploads at Seal time.
meco-championship: no MECO spot today (brief only if an upload is added later).

Tests to pin BEFORE switching each spot (code-level, no backend):
- Storage path/bucket per spot (pure: target + `_getStoragePath` format) and pick rules (types, sources,
  quality/size) as constants.
- Write maps unchanged: P1/P2 `photo_url`; J1 `user_id_proof` + `idproof_imageurl`; J2/I1 `attachmentLink`
  (I1 fallback to stored); S1 `sealPhoto` — via source/normalized-diff checks like earlier PG work.
- Required gates + messages unchanged (profile save gate, JK page-2 ID proof, JK Submit PDF, IAME Submit
  proof, engine seal missing items).
- Cancel keeps previous: move `picker_cancel_keeps_file_test.dart` site list to the component (widget test:
  fake picker returns null → value unchanged) and keep source pins that each migrated site uses `AppFileUpload`.
- Lock: J1/J2/I1 show no upload/remove controls when locked.

## 6b. Built (step 0, 2026-12-23)
- Switched: P1 + P2 (2026-12-23, step 1+2); I1 (step 5, below); J1 + J2 (2026-12-23, step 3+4: `AppFileUpload(spec: kJkIdProofUpload /
  kJkInsurancePdfUpload, url: psIdProofUrl / psPdfUrl, locked, accentColor: kJkTitleMustard, shakeKey, runAction:
  _runBusy)`). S1 still on its old block. Storage paths, pick rules, gates, messages and DB writes unchanged
  (pins: test/unit/pages/jk_upload_spots_test.dart). Approved J1/J2-only changes: Remove while editable (J1 new
  "Remove ID Proof" sets psIdProofUrl = '' on the form only; J2 as before), spec `replaceNotice` =
  `kAppUploadReplaceNotice` shown (info) when Choose is tapped while a file exists, before the picker opens. Source
  sheet restyled to slim 48 dp outline buttons (all galleryOrCamera spots). Remove is ignored while an upload runs
  (before: J2 Remove PDF was tappable mid-upload). Locked + no file shows '-' (before: nothing). Kept quirk: page 0
  Next / Save & Next reload psPdfUrl from attachmentLink (all categories), so Remove + back to page 0 + Next restores
  the saved PDF.
- Switched I1 (2026-12-23, step 5): `AppFileUpload(spec: kIamePaymentProofUpload, label, url:
  _model.paymentProofShownUrl(row?.attachmentLink), locked, accentColor: tertiary, onUploaded, onRemove)` inside the
  kept outer `AppShakeTarget(key: _model.paymentProofShakeKey)`. Same gallery/quality 53/`iame_bucket` +
  `iame_bucket/entry_documents`/'Select'/Success!/Failed to upload data/exception silent; upload stays model-only;
  both `attachmentLink` write expressions byte-identical (Remove -> Save writes the saved link back). Approved I1
  changes: ONE picture (new upload, else saved; none after Remove); "Remove" while editable = model
  `removePaymentProof()` (clears upload + local file, sets `paymentProofRemoved`; onUploaded resets it; no
  storage/DB); Submit proof gate uses `paymentProofStoredLink` ('' after Remove) so a new file is required; replace
  notice on. No Remove busy guard (Save map built before its await, Submit map after the modal confirm). Label:
  'Upload the Transcation' / 'Uploaded Transcation Image' when locked (old texts, misspelling kept); locked + no file
  shows '-' (before: nothing). Pins: test/unit/pages/iame_upload_spot_test.dart. Only S1 left.
- Service `lib/backend/app_upload.dart`: `AppFileKind`, `AppPickSource` (gallery / galleryOrCamera / files),
  `AppIosPrePermission`, `AppPickRules`, `isAllowedMediaFormat` (= `validateFileFormat` rule) +
  `invalidFileFormatMessage`, `UploadTarget` (`folder` = picker `storageFolderPath`; `upload` to
  `file.storagePath`), `FirebaseUploadTarget(uploadFn = uploadData)`, `SupabaseUploadTarget(bucket, folder,
  uploadFn = uploadSupabaseStorageFile)`, `uploadAppFile` (never throws: ok / failed / threw),
  `uploadKeptFile` (deferred: re-path via `selectedFilesFromUploadedFiles` into target folder, as S1 at Seal),
  `uploadedFileFromSelected`, `hasUploadValue`.
- Widget `lib/components/app_file_upload.dart`: `AppUploadSpec` (id, kind, pick, target|null=deferred,
  buttonLabel, removeLabel, messages, emptyValues, preview), `AppUploadMessages` (uploading/success/failure,
  `exceptionIsFailure`), `AppUploadPreview`, picker seam `AppFilePicker` / `DeviceFilePicker`,
  `showAppMediaSourceSheet`, `AppFileUpload`, test seam `debugAppUploadNetworkImageBuilder`.
- Presets `lib/components/app_file_upload_presets.dart`: `kEditProfilePhotoUpload` (P1),
  `kCreateProfilePhotoUpload` (P2), `kJkIdProofUpload` (J1), `kJkInsurancePdfUpload` (J2),
  `kIamePaymentProofUpload` (I1), `kEngineSealPhotoUpload` (S1) + `kEngineSealPhotoSaveTarget`.
- Tests: test/unit/backend/app_upload_test.dart, test/unit/components/app_file_upload_test.dart,
  test/unit/components/app_file_upload_presets_test.dart (preset values + source pins on the 5 screens; when a
  spot switches, replace its source pin with "screen uses preset").
- Dead `iame_pages/upload_document/` deleted.
- Differences to decide/accept before switching (look only unless noted): uploading SnackBar → inline bar;
  FF Roboto source sheet → themed sheet (same choices); bare SnackBars → `showAppMessage` (same texts); P1/P2
  `CachedNetworkImage('')` overlay gone; I1 shows ONE preview (parent passes new ?? stored URL) instead of
  stored + new; S1 tap preview = full-screen view instead of `PreviewUploadedFileWidget` dialog; J1 `null`
  URL treated as no file (today `psIdProofUrl!` would throw); exceptions on P1/P2/I1 are caught + logged
  (no message, as today) instead of escaping as an uncaught error; upload-time spinner was on the button,
  now inline.

## 7. Open questions for the user
1. Allowed image formats: today png/jpeg/gif (+mp4). Drop mp4/gif? Accept webp and heic?
2. Sources: offer Camera + Gallery on mobile for every image spot (today profile + IAME are gallery only)?
3. Compression: one standard (e.g. max 1600 px, quality 70) or keep per-spot values (none/70/53/1000px+70)?
4. Size limits: add a max (e.g. 5 MB image after compression, 10 MB PDF)? (supabase-data to report bucket limits.)
5. Types per spot: IAME payment proof image only — allow PDF receipts? JK ID proof image only — allow PDF? JK insurance PDF only — allow a photo? (Organiser web app must then display PDFs in those fields.)
6. Upload timing: keep upload-on-pick (5 spots) and upload-at-save (engine seal), or unify?
7. Remove: offer Remove on every spot? What does it write — nothing until Save (today J2), '' / null, or 'NA'? Should Save with a removed JK PDF clear `attachmentLink`?
8. Replaced/abandoned files: keep in storage (today) or delete? (Organiser app may hold old URLs — keep recommended.)
9. IAME object path `iame_bucket/entry_documents/` inside bucket `iame_bucket`: keep (identical) or fix for new uploads?
10. Delete the dead `iame_pages/upload_document` component?
11. iOS prompts: component asks Camera only when Camera is chosen and Photos via the existing helper — changes prompt order on P1/P2/S1; OK while App Review is pending, or wait for approval?
12. Engine seal: show an already-saved `sealPhoto` when the page is reopened?
13. Uploading feedback: inline progress in the component instead of the "Uploading file..." SnackBar — OK?
