# qa-reviewer memory
Short, dated facts. Correct or delete wrong entries. Detail lives in the topic files.

- [Review patterns](review-patterns.md) — recurring regressions (caching, eqOrNull, go_router reuse/web back, auth, layout, fonts) + diff scripts
- [Test setup](test-setup.md) — backend-free test recipes, what can/can't be pumped, router/auth fakes, pinned test files
- Intentional behaviours that are not bugs: `.claude/memory/decisions.md`.
- Test layout: `test/unit/<mirror of lib path>_test.dart`; placeholder `test/widget_test.dart` kept.
- 2026-12-06 WS4 weighment Min Weight: rules in `lib/custom_code/weighment_sheet_helpers.dart`; exhaust_org_seal read only for f4/touring/onemake_4w (karting = seal no.). Scratchpad t.txt/an.txt may hold stale runs — check counts.
- 2026-12-06 TA1 tyre lots: pure rules in `tyre_lots_page/tyre_lots_helpers.dart`, writes in `tyre_lots_data.dart`; mobile_scanner 7.5.0 pinned; Tyres button hidden on native iOS only.
- Baselines (latest first): 2026-12-06 TA1 suite 737, analyze 0/39/6 (45). 2026-12-06 WS4 suite 704. 2026-12-06 PG(11) event info round 1 suite 691, analyze 0/39/6. 2026-12-06 PG(10) MECO follow-up + D suite 673, analyze 0 err / 45. 2026-12-05 PG(10) MECO suite 651, analyze 0 err / 45 issues. 2026-12-03 event null-field fixes suite 585 (+6 event_cover_image_test = 591), analyze 45 issues total. 2026-11-30 A3 account delete reauth suite 528, 0/39/6. 2026-11-30 hub compact layout suite 510, 0/39/6. 2026-11-30 driver-signature gate suite 505, 0/39/6. 2026-11-30 scrutiny form rules suite 504, 0/39/6. 2026-11-30 PG(9) suite 490, analyze 0 err / 39 warn / 6 info (count with PowerShell Select-String; bash `grep -c` on the Out-File gave 42). 2026-11-29 PG(8) 460, 0/56/6. Earlier 0/69/6 (11-29), 0/72/6 (11-27). Changes must not exceed the current baseline.
- 2026-12-04 iOS Photos prompt: `requestPhotoAccessBeforeGalleryOnIOS` in `selectMedia` (gallery/multi only; no-op web/Android); pure `shouldAskPhotoAccess` pinned in `test/unit/flutter_flow/permissions_util_test.dart`. permission_handler iOS: `denied` = not asked yet. A "review uncommitted diff" brief may already be committed — check `git show HEAD`.
- 2026-11-29 PG(8) vehicle/kart scrutiny forms: id guard (`vehicleScrutinyIdsOk` / `kartScrutinyIdsPresent`), kart write maps in `kart_scrutiny_helpers.dart`, hub params `vehicleScrutinyRouteParams` (1M4W now gets driverScrutinyID). JK forms still inline maps; `_beginSave` + try/finally guard.
- 2026-11-30 PG(9) driver forms: kart U15 age = `kartDriverAge` (dob today, stored age fallback, 0=unknown) via `_ageOf`; `supaDeserialize<DateTime>` does `.toLocal()` — date-only text parses local midnight (no shift), timestamptz text could shift a day west of UTC.
- 2026-11-30 scrutiny form rules (C2b/C2c/C4) in `scrutiny_form_helpers.dart`: `driverLocked` from loaded row `passed`, buttons via `showDriverScrutinyActions`; signature gate on vehicle forms + (same day) driver forms' scrutineer save (`kDriverSignatureRequiredMessage`, non-Driver branch); pinned by `scrutiny_form_rules_test.dart` (source checks).
- 2026-11-29 SH2 "open form from list" = `HubFormLauncher` (push not awaited) + didUpdateWidget reload; sheet messages via `_sheetScaffoldKey.currentContext`.
- 2026-11-29 JK/IAME entry frames fixed (SafeArea > Column > Expanded(...PageView)); JK helpers `registration_form_helpers.dart` + `jk_form_helpers.dart`, `_runBusy`/`_canWrite` pattern.
- 2026-11-27 R7: create-profile saves `currentUserDocument?.role ?? Driver`; signup writes Driver.
- 2026-11-27 Firestore user doc missing -> `currentUserDocument` stays null (error swallowed) -> "wait until loaded" logic times out.
- 2026-11-27 `functions.weightStatus` unused since W1 but still pinned.
