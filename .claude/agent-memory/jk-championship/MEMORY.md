# jk-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (2026-11-27)
- Organiser: **JK Tyre Motorsports**.
- **JK Tyre FMSCI Indian National Car Racing Championship** (`org_code` CTRJKT, chship_id bf493747-…,
  4 events). Categories by `category_type`:
  - `f4`: Formula 4 Indian, Formula LGB F4, "Formula LBG F4 ROOKIE" (LBG typo, accepted), F1300 Novice Cup
  - `touring`: Indian Super Touring Cars (ISTC), Indian Touring Cars (ITC), Indian Junior Touring Cars
    (IJTC), Super Stock
  - `onemake_4w`: JK Tyre Levitas Cup – Gentleman / Rookie / Media
  - `onemake_2w`: RE Amateurs, RE Professionals (Royal Enfield — two-wheelers)
- **JK Tyre Racing Festival** (`org_code` JKTRF, chship_id dbb4020b-…, 1 event): Indian Formula 4,
  LGB Formula 4, IRL (no `category_type` set).
- Some event-level categories lack `category_type` — known, accepted messy data, but `category_type`
  drives which scrutiny form opens, so flag it when a change depends on it.
- Not this family: RPPL "Indian Racing Festival" — organiser not onboarded, on hold (user 2026-11-27).

## App flow
- Event type `Racing` → JK form. Branch in
  `lib/pages/user_pages/event_actions.dart` (`openEventRegistration`, `entryFormRoute`).
- Form: `lib/pages/user_pages/jk_pages/` — `j_k_registration_component` (pick category) →
  `j_k_registration` (full form, route `JKRegistrationWidget`). Sections depend on `category_type`
  (~L1363, e.g. `touring`).
- Extra vs. karting: teams (`championship_teams`), rookie (`isRookie`, `hasRookieCategory`), ID proof
  image upload, driver profile details.
- Start numbers: `getcategorynumbersCall`, `getUniqueEntryNumberCall`; range `start_number_min/max`.
- Writes: `event_registrations` (insert + per-page updates), `app_users` (update), Firestore `users` (update).
  Storage: insurance PDF → Supabase `jk_bucket/05_insurance_pdfs/`; ID proof → **Firebase Storage**
  `users/{uid}/uploads/` (not jk_bucket) (verified 2026-11-27).
- Form reads `event_categories.category_type`; Preview action and driver scrutiny-form choice read
  `championship_categories.category_type` — they differ where event-level type is null (2026-11-27).
- 5 pages: Basic → Number → Address/Emergency/Profile → Team (skipped for onemake_*) → Insurance/Submit.
- `get_allowed_cars_for_category`, `driver_sharing`, `fuel_fee`, turbo: NOT used by the entry form; allowed cars
  only in open-wheel + one-make 4W vehicle scrutiny forms (2026-11-27).
- Scrutiny by type: f4 → open-wheel vehicle + adult driver; touring → touring vehicle + adult driver;
  onemake_4w → one-make 4W form + adult driver; onemake_2w → two-wheeler vehicle + two-wheel driver
  (see `scrutineer`).

## User answers (2026-11-27)
- Number rule: round 1 lists full range, no reservation (organiser assigns); round 2+ offers driver's round-1
  number by user id, others pick from min–max. Unchosen options stored as `'-'` (intentional).
- `event_categories.category_type` is the correct source. Team only for `f4`/`touring`, asked on a later page
  (intentional). Rookie = driver's choice. RE flow stays. ID proof stays in Firebase Storage (migrate later).
- Ignore "F4 & RE GT Cup Round 1" (not run on platform). JK Tyre Racing Festival is race-control-only
  (onboarding), so missing number ranges/scrutiny config there is expected.

## PG review step 1 (2026-11-29, code unchanged since 0b4ee9a)
- JK form has NO fee/late-fee/payment step (no `payment_amount` write); `pLateFeeDate` unused. DB has
  `events.evenLateFeeDate`, `event_categories.entry_fee/late_entry_fee` (text) if ever needed.
- Rejected entry: P4 Builder falls to `else` → Submit button shows for `rejected` (W:13849-13909) → B6 applies.
- Field lock follows route param `isReadOnly`, not DB status (only buttons follow status).
- `registered_at` = `getCurrentTimestamp` local (C:376, W:13896); IAME uses `.toUtc()` (iame_registration_widget:10053).
- Text "CAPS" = keyboard `TextCapitalization` hint only; nothing normalised on save.

## User answers (2026-11-29, PG-JK review)
- **Team rule: every category that is NOT one-make (`onemake_4w`/`onemake_2w`) must choose a team**
  (today = `f4`, `touring`, and null type which behaves like F4). Teams come from Supabase
  `championship_teams` for the category's championship; store the team name (as today).
- Rejected AND approved entries never open the JK form (same for IAME) — the page must refuse them,
  not just hide the button in the events list.
- Unchosen number options 2 and 3 are both stored as `'-'` (option 2 currently writes `'0'` — fix).
- JK has no fee/payment step in the app, and won't get one (payment handled outside the app).
- No Royal Enfield (`onemake_2w`) rounds left this year — RE-only questions (number page, licence) parked.
- JK form accents = the event's `event_pColour` (user 2026-11-29): JK events `#ffed00` yellow or `#D50000` red today. Not a theme token.
- `event_registrations.category` is NOT NULL (checked 2026-11-29, 0 null rows of 849): the Register
  sheet can't create a NULL-category row; it fails (silently today).

## Number RPCs (verified 2026-12-07, B2 item 2)
- Option 1 list = RPC `get_available_entry_numbers_string(event, category, driver)`: (a) if driver already has a number in the SAME
  category in the championship (status pending_submission/submitted/approved) -> returns ONLY that number; (b) else min–max minus
  numbers held by OTHER drivers in the same category in this event OR championship (same statuses, drafts included). No explicit
  "round" logic. Options 2/3 = `get_category_numbers` (full min–max, no exclusions).
- So JK round 1 is NOT "no reservation": other drivers' picks are hidden (user rule 2026-11-27 says list full range). Reported as mismatch.
- `lot_CompNumber != false` (null too) -> picker hidden, Next writes entry_number 0 (widget ~L3325); no-range message at ~L3356.

## Open
- Field matrix (S0): `field-matrix.md` drafted 2026-11-27 from 0b4ee9a (58 rows) — awaiting user sign-off;
  9 open questions in its §9 (category_type source, team enforcement, 2W licence/number, ID proof storage, …).

## Category flags (user, 2026-11-29) — `event_categories` (copies in `championship_categories`)
- `lot_CompNumber` (true) = driver does NOT pick a number; "Choice of Number will be allocated via Lot",
  entry_number saved as 0. Used by Royal Enfield today; kept as a flag (not category_type) because
  future categories may also use it. Racing-number page is still shown (message only).
- `noTeamName` (true) = no team option for this category. Today = exactly the one-make 2W/4W rows. The
  form's team-page skip still checks `category_type` (onemake_2w/4w); `noTeamName` is the intended rule.
- `isTurboAllowed` (touring: ISTC, Super Stock), `hasRookieCategory` (Levitas Rookie, F4 Rookie) —
  per-category flags; prefer them over category names/types.
- DB 2026-11-29 (Racing events): flags consistent with types; 9 legacy rows have NULL category_type and
  all flags false (incl. old RE rows) — they get the team page today.

## PG (8b) vehicle scrutiny verify (2026-11-29, uncommitted diff)
- Driver Save Draft/Submit writes (KartScrutinyCheck + EventRegistrations updates) key-for-key identical to HEAD in
  touring/F4/1M4W/2W; only change `scrutinised_at` `.toUtc()` and 2W Submit no longer writes spare_engine_number.
- F4 + 1M4W prefill (`get_allowed_cars_for_category` first row: make, cc, min_weight) now fills only empty/"null" fields;
  touring does not use the RPC (calculateMinimumWeight). Check lists: F4 16, touring 22, Levitas 22, RE 2W 22 own list.
- Lists: F4 has no Roll bar padding/window film/windscreen/towing/door/firewall/extinguisher items (open wheel);
  `chk_transponder` hard-coded false in F4 (DB column reused: chk_chain_guard/ballast_fix/seat_mount carry other items).

## PG (9) driver scrutiny verify (2026-11-29, uncommitted diff) — OK with notes
- Adult (f4/touring/1M4W) driver writes key-for-key same as HEAD except: Submit no `created_at`; `scrutinised_at` UTC (via
  `driverScrutineerResultData`, driver_scrutiny_helpers.dart); `isScrutineerOK` = kartOK && driverOK (same logic). 8 required standards unchanged
  (helmet, FHR, overalls, balaclava, undergarments, gloves, shoes, socks) but now one message.
- 2W (RE): `twoWheelGearData` writes each field to its own column in Draft/Submit/Approvals; prefill reads the same columns. Old RE rows still
  hold swapped values (serial cols = standard text, gloves = shoes text), shown as-is in the form until re-saved.
- 2026-12-22 Drivers see events only after entering the championship code (`race_championship.org_code`: `CTRJKT`, `JKTRF`) or when registered. Guest page shows all public events.
- 2026-12-23 UP1 J2 quirk (corrected by main session, same day): `psPdfUrl` is preloaded from `attachmentLink` by page 0 (VEHICLE)
  Next / Save & Next (W:2459, 2622), which EVERY category passes, one-make included — the earlier note "team page / one-make never
  preloads" was wrong. Quirk that remains for all categories: Remove PDF on page 4, then Back to page 0 and Next again restores the
  saved PDF.
  J1 page-2 writes are gated on a non-empty URL (empty box can't wipe the profile).
- 2026-12-23 UP1 J1/J2 now use `AppFileUpload` (uncommitted): paths/writes/gates unchanged. Component Remove ignores the page's
  `_runBusy`, so J1 Remove during page-2 Save & Next can write '' to `app_users.idproof_imageurl` (reported; verify if fixed).
