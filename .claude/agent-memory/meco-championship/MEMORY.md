# meco-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (user-confirmed 2026-11-27)
- Organiser: **MECO Motorsports**. Season order: MECO Meritus Cup first, then the Rotax championship.
- **MECO Meritus Cup** (`race_championship.chship_id` d3ec62d9-…, no `org_code`). Categories:
  **MicroMAX, MiniMAX, OK-Junior, SeniorMAX**. No rows in `championship_categories`; categories are set
  per event in `event_categories`. Older events still show legacy names (Micro, Mini, Junior, Senior,
  MicroMax, MiniMax, SeniorMax) — known, accepted messy data.
- **Rotax – Indian National Karting Championship** (`org_code` RMC, chship_id f3d812a3-…). Categories:
  **MicroMAX, MiniMAX, JuniorMAX, SeniorMAX** (`category_type` karting).
- 2026-11-27 counts: Meritus 4 events, RMC 6 events.

## App flow
- Event type `Karting` → MECO form. Branch in
  `lib/pages/user_pages/event_actions.dart` (`openEventRegistration`, `entryFormRoute`).
- Form: `lib/pages/user_pages/meco_pages/` — `event_registration_component` (bottom sheet: pick category)
  → `meco_registration` (full entry form, route `MecoRegistrationWidget`).
- Category list: `event_categories` for the event, ordered by `category_order`. Duplicate check: "You have
  already Registered for this category in the selected event."
- Start numbers: Option 1 = RPC `get_available_entry_numbers_string` (excludes others' numbers in same
  category/event/championship; locks driver to an existing championship number); Option 2 = RPC
  `get_category_numbers` (full range, nothing excluded). No unique index on entry_number (2026-11-27).
- Corrected 2026-11-27: OK-Junior vs Micro/Mini/Senior strings are FEE text inside a dead `if (false)`
  block, not number-preference text. Only live category string check: "- For 2 Set Tyres" when category
  is exactly 'JuniorMAX' or 'SeniorMAX'.
- Form = 6-page PageView; each page saves on Next only while status `pending_submission`. Writes:
  `event_registrations` (insert + per-page updates), `app_users` + Firestore `users` (address/emergency),
  Firestore `users.prefferedEntryNumber`. No storage upload. Fees/tyre fee read from `event_categories`
  (text, e.g. "INR 29,500") and stored as text.
- Late vs standard fee uses `events.evenLateFeeDate` (null-asserted; some Meritus events have none).
- Scrutiny: karting → kart driver scrutiny + kart vehicle scrutiny + karting sealing (see `scrutineer`).

## User answers (2026-11-27)
- Number rule: driver picks in the championship's first event; number is reserved (hidden from others) and
  reused in later events of the championship. Unchosen option stored as `'-'`.
- Team mandatory in the category sheet. Remarks optional. Payment to two hard-coded accounts (keep).
- Meritus Cup closed for this year (revisit next year); OK-Junior tyre text: next year.

## Driver scrutiny age (PG/DS8 check, 2026-11-29)
- Kart driver scrutiny U15 helmet rule = `app_users.age` < 15 (`kartDriverUsesU15Helmet`, driver_scrutiny_helpers.dart:129). App never writes `age`; stored int, `dob` also exists.
- Data: 370 app_users, 35 no age, 8 age=0; 93/333 stored ages differ from dob-derived (stale); 15 cross the 15 line (14 stored U15 but now 15+). Age rule itself fits MECO (Micro/Mini are U15, Junior ~12-16 mixed).

## PG review of MECO form (2026-12-05)
- Fee helpers now in `lib/pages/user_pages/event_registration_guard.dart`: `lateFeeApplies` (null date = standard fee), `lateOrEntryFee` (empty late fee -> entry fee), `mecoFeeOrZero` (empty -> '0'); used FW:9216-9317, 9886, 10925. But FW P5/P6 validation still rejects '0' (FW:9855-9867) -> category with empty fee cannot pass P5.
- Config 2026-12-05: only one non-demo Karting event with reg window near now: RMC Round 6 (is_public=false, reg end 2026-11-18, late date 2026-10-12, all fees set, categories orders 1-4). Demo "Weekend Race 2026 - Test Event" (chship RACE CENTRAL Demo, is_public=false) uses legacy-style Meritus categories. No open upcoming MECO events yet (next season not set up).
- Sheet (SH:204-252, 422-440) still has no category/team required check (user S0 answer: team mandatory) - open as MD.

## Open
- Field matrix (S0): `field-matrix.md` built 2026-11-27 from 0b4ee9a — draft, awaiting user sign-off
  (39 rows, 9 open questions). Re-verify line numbers if FW/SH change before sign-off.

## B2 item 2 racing-number check (2026-12-07, 8ecb7d2)
- RPC `get_available_entry_numbers_string` locks per driver+category+championship (status pending/submitted/approved) and excludes other drivers' numbers in same category for same event OR championship; no range -> empty list -> M18 message (meco_form_helpers.dart:141-161). Option 2 = whole range, not reserved, no clear-to-none and no Opt1!=Opt2 check; stored "0" if unchosen (M11). No Option 3 in MECO.
- 2026-12-22 Drivers see RMC events only after entering code `RMC` (`race_championship.org_code`) or when registered; MECO Meritus Cup has no org_code = shown to everyone. Guest page shows all public events.
