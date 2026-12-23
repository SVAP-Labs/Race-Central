---
name: jk-form
description: JK registration form (j_k_registration_widget.dart) structure, state helpers, team mapping, step header, uploads (flutter-dev)
metadata:
  type: project
---

File: `lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart` (~12k lines, CRLF, not dart-formatted).
Feedback keys: [[form-feedback-wiring]]. Uploads: [[upload-component]].

- 2026-11-29 JK form (`jk_pages/j_k_registration_widget.dart`, 14k lines, CRLF, not dart-formatted): `locked = widget.isReadOnly || registrationFormLocked(status)` after the row (PG-JK); Save/Submit buttons branch on row status. No payment/fees/date pickers in JK. Pages: 0 basic, 1 numbers, 2 driver, 3 team (skipped when `jkSkipsTeamPage` via animateToPage(4)), 4 insurance PDF + Submit.
- 2026-11-29 JK uploads: ID proof → Firebase Storage (kept per decision); insurance PDF → Supabase bucket `jk_bucket`. Since 2026-12-23 both go through `AppFileUpload` presets (FirebaseUploadTarget / `jk_bucket/05_insurance_pdfs`).
- 2026-12-23 (UP1 J1/J2) JK uploads on `AppFileUpload` (no localFile passed: url-only, else Remove can't clear). Pins: test/unit/pages/jk_upload_spots_test.dart; shake-key pin counts `AppShakeTarget(key:` + `shakeKey:`.
- 2026-11-29 JK page state helpers in `_JKRegistrationWidgetState`: `_runBusy` (double-tap guard + catch → styled error), `_canWrite(id)` (J1), `_refreshRegistrationRow()` (row future cached in the model; call after every event_registrations write), `_refuseEntry()`.
- 2026-11-29 JK team: row stores team NAME, dropdown values are `championship_teams.id`; mapped name→id once when the list loads (`teamInitDone`). Never swap a FlutterFlowDropDown's FormFieldController after its first build (onChanged listener stays on the old one); setting `.value` fires onChanged.
- 2026-11-29 JK step header: `StepProgressHeader` inside the PageView's Padding (Column[header, Expanded(PageView)]), step from `_model.currentPage` set by `onPageChanged` (fires for intermediate pages during animateToPage). Team skip rule = `jkSkipsTeamPage(row)` (noTeamName OR onemake) used by both Next variants on page 2, Back on page 4 and the team-required check on page 3; `jkNeedsTeam` is now only used by tests. Helpers + `jkStepTitles/jkStepIndex` in `jk_form_helpers.dart`; old unused `kJkFormSteps` replaced.
