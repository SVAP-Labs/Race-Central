---
name: code-facts
description: Verified app rules a reviewer must know (dates/serialization, registration window, scrutiny/form rules, uploads, weighment, tyre lots, race history, page template) with where they live and which test pins them
metadata:
  type: project
---

Facts verified during reviews, grouped by area. Each has the file that holds the rule and the pin test.
**Why:** reviews keep needing the same "what is today's behaviour" answers; re-deriving them costs time.
**How to apply:** check the named file still matches before relying on a fact; per-task history lives in
`.claude/memory/project-log.md` (and its archive), not here.

## Auth / profile
- Firestore user doc missing -> `currentUserDocument` stays null (error swallowed) -> "wait until loaded" logic times out (2026-11-27).
- `AuthUserStreamWidget` always builds (StreamBuilder ignores data) - wrapping a button in it is safe (2026-12-23).
- iOS Photos prompt: `requestPhotoAccessBeforeGalleryOnIOS` in `selectMedia` (gallery/multi only; no-op web/Android); pure `shouldAskPhotoAccess` pinned in `test/unit/flutter_flow/permissions_util_test.dart`. permission_handler iOS: `denied` = not asked yet (2026-12-04).

## Dates / serialization (B3, 2026-12-07)
- timestamptz writes use `supaSerializeInstant` (UTC 'Z'); wall-clock columns (dob, sealDate, date, ks_karting_checks.created_at) keep `supaSerialize<DateTime>`. `created_at` type differs per table — check the plan's type list.
- Date-only pickers (local midnight) become prev-day 18:30Z: watch UTC date extraction. Pins in `test/unit/backend/supa_serialize_instant_test.dart`.
- Date-only payment picks (event_registrations paid_at, tyre_PaymentTime) use `supaSerializeDay` = UTC midnight of local day; stable only for zones >= UTC (tests guard on offset).
- `supaDeserialize<DateTime>` does `.toLocal()` — date-only text parses local midnight (no shift), timestamptz text could shift a day west of UTC (2026-11-30).
- FF DateTime ops in flutter_flow_util: `<` = isBefore, `>=` = isAfter||isAtSameMomentAs = !isBefore -> `lateFeeApplies` (`!now.isBefore(d)`) is exact.

## Registration
- `eventRegistrationOpen(event,{now})` = opening date 00:00 IST to end date 23:59 IST (null start = open as before); `registrationOpen(regEndDate,{now})` in `event_registration_guard.dart` is only the end-date half: end DATE inclusive to 23:59 IST via `istToday`; only y/m/d of the end date used (TZ-safe). Closed pending card shows red StatusChip `kRegistrationClosedLabel`; no date check inside forms (user). Pins: `event_registration_guard_test.dart`, `driver_home_test.dart`, `register_sheet_test.dart` (2026-12-19/22).
- IAME has ONE payment section: paid_at/payment_mode/reference mirror the tyre fields (psFeeTransDate unused) — not a bug.
- JK/IAME entry frames: SafeArea > Column > Expanded(...PageView); JK helpers `registration_form_helpers.dart` + `jk_form_helpers.dart`, `_runBusy`/`_canWrite` pattern (2026-11-29).

## Scrutiny forms
- Vehicle/kart (PG(8), 2026-11-29): id guard (`vehicleScrutinyIdsOk` / `kartScrutinyIdsPresent`), kart write maps in `kart_scrutiny_helpers.dart`, hub params `vehicleScrutinyRouteParams` (1M4W gets driverScrutinyID). JK forms still inline maps; `_beginSave` + try/finally guard.
- Driver forms (PG(9), 2026-11-30): kart U15 age = `kartDriverAge` (dob today, stored age fallback, 0=unknown) via `_ageOf`.
- Rules C2b/C2c/C4 in `scrutiny_form_helpers.dart`: `driverLocked` from loaded row `passed`, buttons via `showDriverScrutinyActions`; signature gate on vehicle forms + driver forms' scrutineer save (`kDriverSignatureRequiredMessage`, non-Driver branch); pinned by `scrutiny_form_rules_test.dart` (source checks).
- "Open form from list" (SH2) = `HubFormLauncher` (push not awaited) + didUpdateWidget reload; sheet messages via `_sheetScaffoldKey.currentContext`.

## Scrutineer tools
- Weighment Min Weight (WS4): rules in `lib/custom_code/weighment_sheet_helpers.dart`; exhaust_org_seal read only for f4/touring/onemake_4w (karting = seal no.).
- Tyre lots (TA1): pure rules in `tyre_lots_page/tyre_lots_helpers.dart`, writes in `tyre_lots_data.dart`; mobile_scanner 7.5.0 pinned; Tyres button hidden on native iOS only.
- `functions.weightStatus` unused in lib since W1 but still pinned (verified 2026-12-23).

## Files / uploads
- `isUrlPDF` = Uri path ends .pdf (Firebase `o/a%2Fdoc.pdf?alt=media` + Supabase signed URLs stay true; trailing space false). Pickers return null on cancel; pins in `test/unit/pages/picker_cancel_keeps_file_test.dart` (B1/B5, 2026-12-07).
- `AppFileUpload` (`lib/components/app_file_upload.dart`) + presets P1 P2 J1 J2 I1 S1 (`app_file_upload_presets.dart`); S1 (engine seal photo) not switched yet (2026-12-23).
- AppFileUpload hands a finished upload to onUploaded after its own dispose; parent `safeSetState` skips the model update if the form State is gone (no throw).
- JK J1 Remove guarded by `_model.isBusy`. IAME I1 Remove = model flag `paymentProofRemoved` (gate-only; write fallback byte-identical so Save after Remove writes old link). Shake keys via `shakeKey:` (count pin in jk_form_feedback_test).

## Shared UI / motion
- Motion: `app_motion.dart` (AppMotion, reduceMotion, listEntrance/successPop/errorShake); FFButton press scale pinned in `test/unit/flutter_flow/ff_button_press_motion_test.dart` (2026-12-08).
- Form feedback (`app_form_feedback.dart`: AppSuccessTick/AppShakeTarget/revealFirstProblem): ticks only after success msg on stay-on-page saves; keys live in State/model (never build). ensureVisible inside PageView does NOT shift pages (pinned `app_shake_target_layout_test.dart`) (2026-12-09).
- `AppPage` (`lib/components/app_page.dart`) wraps its Scaffold in `AnnotatedRegion(SystemUiOverlayStyle.light)` like Home/Events. `AppPage.fill` = no scroll/fade/width cap, for self-scrolling web views (Live Timing).
- FlutterFlowWebView key includes width/height: any size change (keyboard, rotate) recreates/reloads the web view (pre-existing).
- Race Results podium = top 3 only (`isPodiumPosition`), approved by the user 2026-12-23 (decisions.md) — may be pinned now.
- Entry List dead category dropdown (`if (false)`) removed 2026-12-23; E1 test in `event_info_helpers_test.dart` asserts it stays gone. `_NoticeTile` is private: only source pins, no data pump.

## Race history (HI1, 2026-12-13)
- Rules+loaders `lib/backend/supabase/driver_race_history.dart` (`RaceHistoryLoader` = generic cache, fake-testable with closures); pages under `race_history/`. Singular race_type 'final' is excluded (pinned in `race_history_qa_test.dart`).
