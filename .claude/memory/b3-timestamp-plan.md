# B3 plan: timestamps stored 5h30 late (2026-12-07, supabase-data) — AWAITING USER OK

Decision (user 2026-12-07): store the real local instant (India / Sri Lanka, +05:30). Past rows are never corrected.

## Root cause
`supaSerialize<DateTime>` (`lib/backend/supabase/database/row.dart:48`) = `toIso8601String()` of a local DateTime, so
no offset ("2026-12-07T14:30:00.000"). Postgres (UTC session) reads it as 14:30 UTC into `timestamptz` = 5h30 late.
Reads: `_supaDeserialize<DateTime>` does `DateTime.tryParse(..)?.toLocal()` — correct for timestamptz (value has +00:00);
for timestamp-without-tz / date the string has no offset, parses as local, `toLocal()` is a no-op (wall clock kept).

## Column types (information_schema, 2026-12-07)
- timestamptz: event_registrations (registered_at, paid_at, tyre_PaymentTime, approved_at, number_allocated_at, dnp_at,
  documentation_at, licence_at), driver_scrutiny + kart_scrutiny_check (scrutinised_at, created_at), tyre_lots
  (assigned_at, created_at), tyre_lot_tyres.created_at, sealing.created_at, engine_seals.created_at,
  app_users.created_at, registration_payments (paid_at, created_at), registration_document_checks.checked_at.
- timestamp WITHOUT tz: app_users.dob, sealing.sealDate, ks_karting_checks.created_at, ks_karting_checks_data.created_at
  (+ pdf_schedule.eventDate, event_branding.*). date: events dates, app_users.insurance_expiry, race_schedule.race_date,
  event_ledger.entry_date.

## 1. Inventory of app writes (driver + scrutineer code; legacy s_o_m/admin not listed)
Paths under `lib/pages/` unless noted. Status: OK = correct instant; WRONG = 5h30 late; WALL = wall-clock column, correct.

| # | file:line | table.column (type) | serialised today | status |
|---|---|---|---|---|
| 1 | scruitneer_pages/tyre_lots_page/tyre_lots_helpers.dart:478 | tyre_lots.assigned_at (tstz) | now.toUtc().toIso8601String() | OK |
| 2 | user_pages/01_vehicle_scrutiny_pages/kart_scrutinycheck/kart_scrutiny_helpers.dart:152 | kart_scrutiny_check.scrutinised_at | toUtc ISO | OK |
| 3 | user_pages/02_driver_scruitny_pages/driver_scrutiny_helpers.dart:85 (adult, kart, 2W driver forms) | driver_scrutiny.scrutinised_at | toUtc ISO | OK |
| 4-7 | 01_vehicle_scrutiny_pages: onemake4_w ...widget.dart:5982, open_wheel ...:5270, touring ...:6386, two_wheeler ...:4743 | kart_scrutiny_check.scrutinised_at | supaSerialize(getCurrentTimestamp.toUtc()) | OK |
| 8 | iame_pages/iame_registration/iame_registration_widget.dart:10110 | event_registrations.registered_at (Submit UPDATE) | toUtc ISO | OK |
| 9 | jk_pages/j_k_registration/j_k_registration_widget.dart:11916 | event_registrations.registered_at (Submit UPDATE) | supaSerialize(...toUtc()) | OK |
| 10 | jk_pages/j_k_registration_component/..._widget.dart:370 | event_registrations.registered_at (INSERT) | toUtc | OK (trigger overwrites anyway) |
| 11 | meco_pages/meco_form_helpers.dart:384 (mecoSubmitData) | event_registrations.registered_at (Submit UPDATE, not overridden by trigger) | supaSerialize local | WRONG |
| 12 | meco_form_helpers.dart:342 (mecoEntryFeeData) | event_registrations.paid_at (user-picked date+time, local) | supaSerialize local | WRONG |
| 13 | meco_form_helpers.dart:362 (mecoTyreSaveData) | event_registrations.tyre_PaymentTime | supaSerialize local | WRONG |
| 14 | meco_form_helpers.dart:382 (mecoSubmitData) | event_registrations.tyre_PaymentTime | supaSerialize local | WRONG |
| 15 | iame_registration_widget.dart:9834 | event_registrations.tyre_PaymentTime (Save) | supaSerialize local | WRONG |
| 16 | iame_registration_widget.dart:9865 | event_registrations.paid_at (Save) | supaSerialize local | WRONG |
| 17 | iame_registration_widget.dart:10099 | event_registrations.tyre_PaymentTime (Submit) | supaSerialize local | WRONG |
| 18 | iame_registration_widget.dart:10128 | event_registrations.paid_at (Submit) | supaSerialize local | WRONG |
| 19 | backend/user_setup.dart:26 (newAppUserRowData) | app_users.created_at (tstz, default now()) | supaSerialize local | WRONG (could simply be omitted: DB default now()) |
| 20-22 | scruitneer_pages/sealing_pages/components/create_karting_component_widget.dart:759; re_seal_karting_component_widget.dart:799, :879 | sealing.created_at (tstz, default now()) | supaSerialize(getCurrentTimestamp) | WRONG (could be omitted: default now()) |
| 23 | iame_event_registration_widget.dart:502 | event_registrations.registered_at (INSERT) | supaSerialize local | WRONG but moot: trigger stamps now() on INSERT |
| 24 | meco_form_helpers.dart:108 (mecoNewEntryData) | event_registrations.registered_at (INSERT) | supaSerialize local | WRONG but moot (trigger) |
| 25 | scruitneer_pages/sealing_pages/engine_seal_page/engine_seal_page_widget.dart:4754 | sealing.sealDate (tswotz) | supaSerialize local | WALL (keep) |
| 26-27 | authentication/auth_2_edit_profile/auth2_edit_profile_widget.dart:1964; edit_profile_auth_2/edit_profile_auth2_widget.dart:1595 | app_users.dob (tswotz) | supaSerialize(picked local) | WALL (keep; must never go UTC: DOB would shift a day) |

Counts: WRONG that matter = 12 (#11-22: 4 MECO + 4 IAME + 1 signup + 3 sealing); WRONG but moot (trigger) = 2 (#23, #24);
OK = 10 sites (#1-10, 9 distinct write paths); WALL = 3 sites. Table setters (`row.paidAt = x`) are not used for these writes.
Firestore `last_active_time` is not Supabase (ignore). Also no app write found for approved_at, number_allocated_at, etc.

Side effect found: re-saving an existing `paid_at` / `tyre_PaymentTime` (psFeeTransDate / psTyreTransDate are read from the
row and re-sent when the user did not pick a new date). Today read = toLocal (+5h30 vs entered), write = local without offset
=> the stored time DRIFTS +5h30 on every re-save. After the fix a re-save is idempotent (instant preserved).

## 2. Reads / display
- Deserialise is correct for tstz (`toLocal`). Displays (kart scrutiny form `scrutinisedAt` via dateTimeFormat, IAME/MECO
  paid_at / tyre_PaymentTime date pickers, tyre lots assigned_at) format the device-local value.
- After the fix: new rows show the true local time on any device in +05:30 (device tz decides on web = browser tz). OLD wrong
  rows keep showing 5h30 late (not corrected, by decision); nothing already-correct shifts. The 10 already-correct sites keep
  working unchanged (same output text).
- sealDate / dob read as wall clock — unchanged. PDF/Excel sheets in custom_code do not read these tstz columns (grep: none);
  sealDate is passed to the seal sheet as wall clock — unchanged. No screen shows a shifted time because of the fix.

## 3. Fix options
- A (RECOMMENDED): per-site helper. Add `String? supaSerializeInstant(DateTime? v) => v?.toUtc().toIso8601String();` next to
  `supaSerialize` in row.dart (comment: only for timestamptz columns). Apply to the 12 sites (#11-22) and optionally #23/24 (moot,
  but keeps code uniform) and migrate the 9 inline `.toUtc()` sites to it (same text, behaviour identical). For #19/#20-22 either
  use the helper or drop the field and let `default now()` stamp it (changes nothing visible; prefer helper to keep behaviour).
  Leave `supaSerialize<DateTime>` untouched so dob, sealDate, date columns stay wall-clock.
- B (rejected): change `supaSerialize<DateTime>` globally to UTC 'Z'. Postgres drops the zone for `timestamp`/`date`: dob picked
  as local midnight 1990-05-17 00:00 IST becomes 1990-05-16T18:30Z -> stored 16 May (a day off); sealDate -5h30; date-only
  columns (events, race_date, insurance_expiry) a day early. Unsafe.
- C (rejected): column-aware map inside supaSerialize (set of tstz column names). Fragile: `created_at` is tstz in some tables and
  tswotz in others; setField only knows the column name, not the table.
Optional later (not needed): make the table-class setters of tstz columns call the helper, so the Dart classes are safe by design.

Steps in order: (1) add helper + unit tests; (2) switch MECO helpers (mecoEntryFeeData, mecoTyreSaveData, mecoSubmitData,
mecoNewEntryData) — these are pure functions already; (3) IAME widget 4 sites (inline; extract nothing, just wrap); (4) user_setup +
3 sealing sites; (5) migrate the 9 inline toUtc sites; (6) qa-reviewer review; user tests with test event + test login and checks
rows in the Supabase dashboard (event_registrations of the test registration, sealing, kart_scrutiny_check) against wall clock.

## Tests to add (pure unit, no backend)
- helper: DateTime(2026,12,7,14,30) -> ends with 'Z'; `DateTime.parse(out).isAtSameMomentAs(input)`; DateTime.utc input unchanged; null -> null.
- guard: `supaSerialize<DateTime>(DateTime(1990,5,17))` stays '1990-05-17T00:00:00.000' (no 'Z') — pins dob/sealDate/date columns.
- payload builders: mecoEntryFeeData / mecoTyreSaveData / mecoSubmitData / mecoNewEntryData / newAppUserRowData give 'Z' strings
  equal to the input instant; scrutiny + tyre-lot builders unchanged (existing tests).
- Local timezone cannot be forced in `flutter test` on Windows; assert on instants (isAtSameMomentAs) and the 'Z' suffix, not on the 14:30 text.

## Impact on the organiser web app (shares DB)
- No schema change. New rows from the app become correct instants; old rows stay 5h30 late, so organiser lists/exports sorted by
  registered_at / paid_at mix both populations around the fix date — note the release date (MECO/IAME-pay/sealing/signup release;
  scrutiny + IAME/JK registered_at were already fixed earlier, see project-log DS10/J9). Organiser web must render timestamptz in
  Asia/Kolkata (or browser tz); it already reads these columns, nothing in its queries breaks.
- approved_at is stamped by the DB trigger; the app never writes it.

## 4. DB triggers / defaults
- `event_registrations_stamp_times` (BEFORE INSERT OR UPDATE): INSERT sets `registered_at := now()` (true UTC instant) and re-stamps
  `approved_at := now()` if given; UPDATE re-stamps `approved_at := now()` only when it changed. It does NOT touch registered_at on
  UPDATE, so the Submit-time `registered_at` writes (#8, #9, #11) are real and must be correct; the INSERT writes (#10, #23, #24)
  are redundant and could be removed (separate cleanup; behaviour identical).
- tstz `created_at` columns default `now()` (app_users, sealing, driver/kart scrutiny, tyre_lots, engine_seals): the app can omit
  them (#19-22). `race_cases`/`race_incidents` touch updated_at, `race_requests` stamps submitted_at: organiser-side only.

## Decisions needed
1. Approve option A (per-site helper).
2. #19-22: keep sending created_at (helper) or omit and rely on `default now()`? (Recommend helper = no behaviour change.)
3. Also remove the redundant INSERT-time registered_at writes (#10, #23, #24)? (Recommend leave; low value.)
4. Confirm: old rows stay as they are; release date recorded in project-log so organisers can tell the populations apart.
