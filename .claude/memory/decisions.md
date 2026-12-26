# Confirmed decisions

Only things the user has confirmed. Newest first. Format: date — decision — why.
Grouped by TOPIC (reorganised 2026-12-23, text and dates unchanged); newest first inside each topic. Add a new
decision at the top of its topic. A decision replaced by a newer one moves to `archive/decisions-superseded.md`
with a pointer. Lines starting with ↳ are cross-reference notes added during the reorganisation.

## Contents
1. [Scope, process & agents](#scope-process--agents)
2. [UI & design](#ui--design)
3. [Driver home, events & event codes](#driver-home-events--event-codes)
4. [Event info pages (results, live timing, track info)](#event-info-pages-results-live-timing-track-info)
5. [Registration — all championships](#registration--all-championships)
6. [Registration — IAME](#registration--iame)
7. [Registration — JK](#registration--jk)
8. [Registration — MECO](#registration--meco)
9. [Uploads (UP1)](#uploads-up1)
10. [Scrutiny, sealing, weighment & tyre lots](#scrutiny-sealing-weighment--tyre-lots)
11. [Auth, roles, routing & profile](#auth-roles-routing--profile)
12. [Push notifications](#push-notifications)
13. [Releases, branches & stores](#releases-branches--stores)
14. [Data, Supabase & timestamps](#data-supabase--timestamps)
15. [Testing](#testing)

## Scope, process & agents

- 2026-11-27 — Agent models: `opus` for flutter-dev and qa-reviewer (behaviour-preserving changes to huge
  generated files); `sonnet` for championship agents, scrutineer, supabase-data, ui-designer,
  release-platform (reading/documenting, lower risk). Main session stays Opus. Revisit if quality drops.
- 2026-11-27 — Domain representative agents, one per championship family (a family shares one entry
  form): `meco-championship`, `iame-championship`, `jk-championship`, plus `scrutineer`. They advise and
  verify, they don't write app code. RPPL not onboarded — on hold, no agent.
- 2026-11-27 — Restructure step by step, carefully. — D2.
- 2026-11-27 — User reviews and commits changes themselves; agents don't commit unless asked.
- 2026-11-27 — Organiser-era pages (SOM/Sporting, admin) are legacy and will be deleted later.
- 2026-11-27 — Added a `ui-designer` agent: uniform, high-polish UI within the existing brand colours.
- 2026-11-26 — Leave FlutterFlow fully; Claude Code owns the code. User may still ask to cherry-pick
  specific commits from the `flutterflow` export branch. — Migration to hand-maintained Flutter.
- 2026-11-26 — Generated code may be refactored, properly, without changing core functionality, and
  without changing colours/visual look (no monochrome). — Protect the existing UX.
- 2026-11-26 — App is for Drivers and Scrutineers only; organiser features live in a separate
  organiser web app that shares the Supabase DB. — Scope.
- 2026-11-26 — Agent memory lives in the repo under `.claude/`. — Versioned, travels with code.

## UI & design

- 2026-12-23 — YouTube channel button on Live Streaming stays red (`theme.error`) (user).
- 2026-12-22 — Text must not be too bold (user): titles and buttons at most w600, other text w500 or lighter. Sheets use slim buttons, not tiles.
- **2026-12-22 — Reference UI = shared page template.** `AppPage` (`lib/components/app_page.dart`), built from the approved driver Home/Events look, is the standard for every page restyled from now on (not a separate showcase screen). Track Info: new look + better layout allowed, same data.
- 2026-12-21 — Driver UI redesign (user approved the mockup): large photo banner, navy (`tertiary` darkened) + gold, rounded cards, for ALL championships. Drivers land on the new Home after login (was last chosen event / events list). Driver screens first, scrutineer screens later.
- 2026-12-19 — Offline bar (user): app-wide "No internet connection. Changes can't be saved until it's back." bar only for OFFLINE (no weak-network meter — not measurable reliably; slow saves keep their own errors). Network drops in the hub status (badge/filter mismatch after a half-finished save, failed lookup showing Pending) are accepted. Package `connectivity_plus` (ACCESS_NETWORK_STATE only; iOS privacy manifest empty).
- 2026-12-08 — Motion: light, purposeful animation only (transitions, press feedback, skeletons, once-only list
  entrance, message feedback), all <300 ms, respects reduce-motion, no new deps or animation assets. Don't
  change `assets/jsons/Speedometer.json` for now (user).
- 2026-12-08 — Form feedback (user): (A) remaining raw SnackBars → showAppMessage (same text/timing);
  (B) Save button shows a ~1 s success tick after a successful save where the user stays on the page (never
  delays save/navigation, re-tap allowed); (C) on a refused save the problem field/section shakes AND the page
  scrolls to the first problem (user approved the scroll). Validation rules, messages, saved data and
  navigation unchanged; reduce-motion respected. Rolled out per group: driver scrutiny, vehicle scrutiny,
  sealing, registration (MECO, IAME, JK).
- 2026-11-29 — Entry-form accent colour = the event's `events.event_pColour` (passed to forms as
  `eventpColour`), set by the organiser — NOT a fixed theme colour, so a colour change in the organiser
  app updates the form. "JK yellow" = JK events' `#ffed00` (other JK events use `#D50000`); IAME's
  "blue" is its event colour `#0A47A2`. Don't replace event-colour fills with theme tokens.
  JK events stay `#ffed00` (user). JK page titles + text/icon accents on white keep the mustard
  `#D4B91F` (one constant in `jk_form_helpers.dart`); fills (buttons, progress bar) use the event colour.
- 2026-11-28 — Driver/Scrutineer nav bars share one component (`lib/components/app_nav_bar.dart`);
  each role keeps its own tab list and page loading. Main tabs switch with `go`; Profile is pushed.
- 2026-11-27 — No dark mode; light theme only. — Races are run in daytime. — D4.

## Driver home, events & event codes

- 2026-12-23 — RR1 Driver Requests ON HOLD (user): under discussion with organisers, who don't want to make filing complaints too easy (more useless workload for officials). Don't build until the user reopens it.
- 2026-12-22 — Event codes (user): use the existing `race_championship.org_code`, no Supabase change. Hiding events is only to satisfy organisers, not data protection. The guest ("Skip") page shows every public event without a code. Events page opens on Registered.
- 2026-12-13 — HI1 race history (user): reached from the Race tab only; lists only approved registrations of events whose end date has passed; past events are read-only (tiles like Race Day minus live timing/stream) and never open the registration form; show the driver's own result on the card if feasible.
- 2026-12-12 — EC1 rule (user): once an event's date has passed, set `event_registrations."isEventCompleted" = true` for ALL its registrations, whatever their status (approved, pending, rejected, …). Why: drivers no longer need finished events on their home page. Rule = day after `eventEndDate` (IST), no grace days; every event has an end date (no fallback). The job touches ONLY `event_registrations` — not `events.event_status`, not `event_categories."isEventCompleted"` (user 2026-12-12).
- 2026-12-11 — Organiser app will give every event a DEFAULT banner + cover image (user, organiser side). Why: the live FlutterFlow driver home page does `cardEventsRow!.eventCoverImage!` and crashed with a null-check for all drivers still listed on an event without a cover image (found: "JK Tyre Racing Festival 2026 Round 1", 15 registrations with isEventCompleted=false). This branch's home page is already null-safe (`?? ''` + errorBuilder) — keep it that way. Also seen: `championship_categories` "LGB Formula 4" has `category_type` NULL → FlutterFlow build shows "Error in Fetching category" on Driver Scrutiny (organiser data, not fixed here).
- 2026-11-28 — Event fields (dates, cover image, championship, colours) are made mandatory in the
  organiser web app (user does it). This app only guards so one bad row can't crash a list. No SQL
  proposal. Finished events are hidden by organisers; this app does not filter by date (list stays
  ordered by start date, nearest first).
- 2026-11-28 — Race Day "Championship" button hidden (did nothing). Race Day sign-out when the profile
  has no name stays as is (handled via landing page).

## Event info pages (results, live timing, track info)

- 2026-12-23 — Live Timing (user): hidden on View Details (event details) because there is no permission to show the timing providers' websites there; Race Day keeps its Live Timing button. Switch `kShowLiveTimingInEventDetails` (event_info_helpers.dart).
- **2026-12-23 — Race Results podium:** only finishing positions 1–3 get the gold badge/tint (`isPodiumPosition`); other rows neutral (was every row gold).
- **2026-12-22 — Track Info:** page title stays "Track Info"; the track photo is a separate card below the name/location card, never mixed into the header/banner; missing or broken photo shows a "No track image" card.
- 2026-12-06 — Results (E3, replaces the earlier E3 rule): `events.results_published` is NOT used.
  Whatever `race_results` rows exist are shown ("show all we have"); a race with no rows shows
  "Results are yet to be published." New task TA1: tyre allocation on the scrutineer side.
- 2026-12-06 — PG (11) event info pages, round 1: E1, E2, E4, E5, E6, E7, E8, E9, E12, E13, E16, E17.
  E3: results not published → show "Results are yet to be published" (no rows). E15: entry list shows
  `status = 'approved'` entries, sorted by entry number. **No real/international names or fake
  placeholder data anywhere in the app** (e.g. "Max Verstappen", "Lewis Hamilton", "Red Bull Racing",
  "Formula 1", "Spa", "7.004 km", "LIVE") — dangerous for the business (implies endorsement / fake
  data). Empty values show '-' or a generic message. Later: E10, E11, E14, E18; visual pass E20–E22.
  After this: Play Store.
  ↳ The E3 part was replaced the same day by "2026-12-06 — Results (E3 …)" in this section.

## Registration — all championships

- 2026-12-22 — Registration opening date (user): Register is hidden until `eventRegStartDate`. Same rule applied to unfinished entries.
- 2026-12-19 — Registration deadline (user): `events.eventRegEndDate` is inclusive — open until 23:59 IST on that date (before: closed at 00:00 of the end date; organisers had been entering the next day as a workaround and will now enter the real last day). The deadline is FIRM for everyone: unfinished `pending_submission` entries can't be continued after it (no grace, no until-event-start — would create indiscipline; late entries use the late-fee date, or the organiser moves the end date). Their card shows "Registration Closed - Contact Organiser". No date check inside the entry forms (hiding the button is enough).
- 2026-12-07 — Racing numbers (B2 check answers, user): (a) JK round 1 must NOT reserve numbers — organiser wants the whole range open. Today the Supabase RPC `get_available_entry_numbers_string` hides numbers held by other drivers (drafts too). Fix is an SQL proposal for that RPC, NOT now: JK is already in round 3 this season, so it only matters for the next season's round 1 (check organiser-app impact then). (b) IAME has only two number options; `entry_number_3` not written (NULL) is fine. (c) Each category has its own number range; a driver's number in a category is theirs and no one else can take it — current RPC behaviour is correct.
- 2026-12-04 — Fees when a category leaves them empty (user): late period with no late fee = normal entry fee;
  only the entry fee has a late version (tyre/fuel never); any other empty fee = 0 (MECO). No late-fee date =
  normal entry fee.
- 2026-11-28 — Entry approval = `event_registrations.status = 'approved'` everywhere in this app. Race
  Day (driver home) lists approved, not-completed entries (was `somOK = true`). Events list "Approved"
  status opens Race Day. Rejected entries get no button. — One rule for "approved"; DB had 84 rows
  approved with somOK false (all past events).
- 2026-11-27 — Rejected registrations can't be resubmitted. Upload: one shared image+PDF component for
  the whole project (uniformity); cancelling a picker keeps the previously uploaded file.
- 2026-11-27 — **S0 answers (registration forms), user-confirmed:**
  - Racing numbers, karting (MECO, IAME): driver picks a number in the first event of the championship;
    it is reserved for that driver and hidden from others; later events of the same championship reuse it.
  - Racing numbers, JK: first round lists the whole range with no reservation (organiser assigns at their
    discretion); from round 2 the driver's round-1 number is offered (by user id); drivers without one pick
    from min–max.
  - Unchosen number options are stored as `'-'` (not NULL — avoids NULL errors). Keep.
  - `registered_at` = time the form is submitted. Keep.
  - One registration per driver per category per event, whatever its status; no resubmit of rejected entries.
  - Team: mandatory in the category sheet for MECO/IAME; JK asks for it on a later page, only for `f4` and
    `touring` (one-make 2W/4W have no teams). Keep.
  - JK form takes `category_type` from `event_categories` (an event may run only some championship
    categories). Royal Enfield flow stays as it is.
  - Payment: bank details and QR stay hard-coded (safer while Supabase security is open). IAME pays to one
    account, MECO to two. Organiser web app relies on the payment/registration columns the forms write.
  - IAME declaration checkbox stays pre-ticked. Medical answer should be stored but needs a new column — later.
  - IAME payment-proof image upload (inline on payment page) is mandatory and live.
  - Remarks (MECO) are optional.
  - JK rookie: driver chooses (checkbox), not derived from category. ID proof stays in Firebase Storage for
    now; migrating it is a later, non-trivial task.
  - Category age/weight limit checks and OK-Junior tyre text: next year, not this year.
  - Some events (e.g. JK Tyre Racing Festival) are used only for race control to onboard organisers — no
    scrutiny/registration data expected; don't treat missing config there as a defect.
  - CTRJKT "F4 & RE GT Cup Round 1" was not run on this platform — ignore its data.
  - Closed: IAME Series India R5, MECO Meritus Cup (revisit next year). Winter Cup is starting.
- 2026-11-27 — Keep a separate registration form per championship (IAME, JK, MECO…): each needs
  different data (racing collects much more than karting). Share sections, not one merged form.

## Registration — IAME

- 2026-12-07 — IAME has ONE combined payment (entry + tyre + fuel): the single payment date is written to both `paid_at` and `tyre_PaymentTime` (form uses `datePicked ?? psTyreTransDate` for both) — intended, keep. `psFeeTransDate` is unused state.
- 2026-11-29 — IAME form page 3 (address + emergency contact) is filled from the driver's Firestore
  profile, not the registration row. Intentional: these are personal details that don't change per
  entry. Don't "fix" it.
- 2026-11-29 — A submitted IAME entry form is view-only (all fields locked, not just the declaration).
  No banner hiding for landscape + keyboard (known limit accepted).
- 2026-11-29 — IAME Submit requires the payment screenshot (new upload or one saved earlier); a draft
  can still be saved without it. After submitting, the declaration checkbox stays visible (ticked) but
  is locked. — Payment proof is mandatory; the agreement must not change after submission.
- 2026-11-28 — IAME form: Category AND Team are required in the registration sheet (Register does nothing
  without them). Late fee follows each event's own `evenLateFeeDate` (never a fixed date): from that date
  the late entry fee replaces the entry fee in the shown total and in `payment_amount`. Medical answer is
  stored in `event_registrations.medical_disclosure` (text 'Yes'/'No', column added by the user).
  Rejected entries can't be saved or submitted. Approved entries never open the form (Race tab only).
  Typed CAPS/Title text is stored the same on every platform. `registered_at` written by the app is UTC
  from now on (existing rows unchanged).

## Registration — JK

- 2026-11-29 — JK form (PG-JK): rejected and approved entries never open the registration form, for JK
  **and IAME** (page refuses them, not only the events-list button). Team required for every non-one-make
  JK category. Unchosen JK number options 2 and 3 both stored as `'-'`. JK gets no fee/payment step. JK
  accents use a JK yellow, not IAME's blue. JK form fixes A (J1, J3, J4) approved; J2 dropped (DB
  `category` is NOT NULL). Group C waits for the user to approve the plan.
  Follow-up answers (same day): J1 save guard yes; J2 → show a warning in the Register sheet when no
  category is picked; J3 yes; IAME page-3 save should ALSO write address/emergency to Supabase `app_users`
  (like JK). Preview + driver scrutiny-form choice must read `event_categories.category_type` (C7 yes;
  ignore "F4 & RE GT Cup Round 1"). C1 = only the empty-rookie crash (event colour + banner are now
  mandatory at event creation). One-make: no team. No number range → message "contact the organiser".
  FMSCI circular link stays as is (external).
  JK insurance PDF is mandatory for Submit (new upload or one saved earlier); a draft Save without a PDF
  may still store 'NA' in attachmentLink (like IAME's payment proof rule).
- 2026-11-29 — JK category behaviour comes from `event_categories` flags, not names/types:
  `lot_CompNumber` (number by lot, driver doesn't pick — RE today, kept as a flag for future
  categories), `noTeamName` (no team page; one-make types also skip), `isTurboAllowed`,
  `hasRookieCategory`. JK form shows the same step header as IAME, counting only pages the driver sees.

## Registration — MECO

- 2026-12-05 — PG (10) MECO follow-up: M9 a "0" fee (free category) passes the payment step (no
  payment mode / amount / UTR / date required for that fee); M10 Submit saves the remarks as typed;
  M11 KEEP "0" for unchosen Option 2 (organiser app reads it; '-' only after it's confirmed there);
  M12 not in MECO — part of B3; M18 message when Option 1 empty / no numbers available; M20 case
  normalisation on all platforms (as IAME/JK J10); MD6 "2 Set Tyres" matches JuniorMAX/SeniorMAX
  case-insensitively; emergency phone keeps MECO's own split; D visual pass like JK group D.
- 2026-12-05 — PG (10) MECO entry form: fix group A (M2, M3, M6, M7, M8, M13, M14), group C (M15 frame,
  M17 step progress header, M19 styled messages), M1 (Submit only for pending_submission; refuse
  approved/rejected like IAME/JK), M4 (sheet requires Category + Team), M5 (date-picker cancel keeps
  date), M16 (view-only once submitted, like IA1). NOT yet decided: M9 fee "0", M10 remarks on Submit,
  M11 Option 2 "0" vs '-', M12, M18, M20, MD6; visual pass D later.
  ↳ M9, M10, M11, M12, M18, M20, MD6 were decided in "2026-12-05 — PG (10) MECO follow-up" above.
- 2026-11-27 — MECO Meritus Cup categories: MicroMAX, MiniMAX, OK-Junior, SeniorMAX. Rotax (RMC):
  MicroMAX, MiniMAX, JuniorMAX, SeniorMAX. IAME categories in the DB are correct. Messy DB data
  (legacy names, typos, missing `category_type`) is known and accepted — don't clean up unless asked.

## Uploads (UP1)

- See also: "2026-11-27 — Rejected registrations can't be resubmitted. Upload: one shared image+PDF component…" under Registration — all championships.
- 2026-12-23 — JK insurance PDF quirk kept as today (user): Remove PDF on page 4, then Back to page 0 (Vehicle) and Next restores the saved PDF (preload on page 0 Next, W:2459/2622, all categories incl. one-make). Not to be fixed unless the user asks.
- 2026-12-23 — UP1 approved behaviour changes (user, exceptions to "no functional changes"): (a) IAME payment proof shows ONE picture (current file: new pick, else saved). (b) Choosing a new file when one exists tells the driver the old one will be replaced/deleted. (c) Registration forms (JK ID proof, JK insurance PDF, IAME payment proof) get a Remove button, available only until the form is submitted (locked after). Answered 2026-12-23: REPLACE ONLY — old files stay in storage, never deleted; message "Your current file will be replaced by the new one." JK ID proof Remove clears only the form box (new proof required before Submit); the profile keeps the old proof until a new one is uploaded.
- 2026-12-23 — UP1 shared upload component (user): go ahead, but NO Supabase changes and NO functional changes — every spot keeps today's types, sources, compression, storage path, upload timing, DB writes, required/lock/remove behaviour (quirks kept, listed as later candidates); only the look becomes uniform. The 13 proposal questions are therefore answered "keep as today"; dead IAME `upload_document` may be deleted.

## Scrutiny, sealing, weighment & tyre lots

- See also: "2026-12-07 — B5 (user): engine seal page signature sheets…" under Data, Supabase & timestamps.
- 2026-12-19 — Scrutiny hub status (scrutineer request, user chose): three separate statuses — OK (scrutiny OK), In Progress (not OK, a scrutineer saved the vehicle or driver check at least once = `scrutinised_at` set on `kart_scrutiny_check` or `driver_scrutiny`), Pending (no scrutineer save yet). Filter ALL / OK / In Progress / Pending; card badge shows the same (In Progress = brand blue `tertiary`). No DB change.
- 2026-12-19 — Kart driver scrutiny form (user): Competition Number is display-only (registration entry number, never saved); Scrutineer Name is not typable (Save stores the logged-in scrutineer's name); "Scrutiny OK" stays gated on Comments being filled (intentional); helmet standard is mandatory on Submit and must match the age list (U15 / 15+). No new fields — the form's contents are fine as they are. Signature uploads give up after 30 s and keep the drawing for a retry.
- 2026-12-06 — TA1 spec answers (user): a comp no may hold SEVERAL lots, no limit (e.g. 1 Practice +
  2 Race). Driver view SHOWS tyre barcodes (drivers cross-check too). Allocation sheet ON HOLD. Old/legacy
  lots ignored (only new events from now on). No "register now" from cross-check and no scan log. Driver
  "Allocated Tyres" button always shown; before assignment it says not assigned yet. iPhone: feature not
  needed (scrutineers use Android) — hide Tyres on the iOS app, no Info.plist change; web stays.
  Scrutineer Tyres screen gets a quick "Scan to check" button that opens the camera at once and shows
  which lot / comp no a tyre belongs to. Delete lot: only the Scrutineer role (user 2026-12-06; drivers
  never); kept the organiser guard "only while unassigned"; no lot edit.
- 2026-12-06 — TA1 tyre lots move to the scrutineer (organiser pages removed once live; nothing
  tyre-related stays organiser-side, incl. the tyre allocation sheet). Flow: scrutineer REGISTERS lots
  first (scan tyres by phone camera or scanner gun; Race/Practice asked per batch), ASSIGNS lots to comp
  nos manually ~3–4 h later, then CROSS-CHECKS (wrong-competitor only for now, no Practice/Race rule).
  Scope: karting only — events with eventType `Karting` or `Karting_IAME` (one constant, expand later).
  Driver Race Day "Allocated Tyres" shows the driver's assigned lots (read-only). Engine seals (organiser
  `engine_seals` table, max 2 per comp, also in the bundle since 2026-12-06): NOT now — separate later task. Port logic only from the organiser bundle
  (`.claude/reference/organiser_tyre_lots_bundle.md`) — no Riverpod; this app's patterns.
- 2026-12-06 — Vehicle scrutiny prefill copies from the previous record even if it was NOT
  submitted. Trigger function `public.prefill_vehicle_scrutiny_details()` (BEFORE INSERT on
  `kart_scrutiny_check`, trigger `trg_prefill_vehicle_scrutiny_details`): the user removed
  `and ks."isSubmited" = true` directly in Supabase (verified live 2026-12-06). Still required:
  same driver + exact category text + same championship + earlier event + `chassis_number is not
  null` (blank '' chassis NOT skipped — user's choice). Copies 16 vehicle/equipment columns, never
  checks/result/signature. Undo: add the line back above `and ks.chassis_number is not null`.
- 2026-12-06 — Weighment sheet (WS4): add a **Min Weight (kgs)** column right after Name. Measured
  weights stay on PAPER only (never saved in the app). Generic rule, no category names in code:
  1) `event_categories.min_weight` entered (> 0) → print it for every entry of that category;
  2) not entered → the entry's vehicle-scrutiny minimum weight (today `kart_scrutiny_check.
  exhaust_org_seal`, only for category types whose form records it: f4, touring, onemake_4w — for
  karts that column is the exhaust SEAL number and must never be read; move to the proper column with
  VC1); 3) nothing → blank, written by hand. Organisers fill category minimums where fixed; leave
  empty (not 0) where calculated per vehicle. No "Minimum Weight:" header line any more; title lines centred.
- 2026-12-03 — Scrutiny list Team filter: all `championship_teams` of the event's championship (replaces
  by-category, 2026-12-02; not from the event's entries), each name once; a few extra teams are fine.
  The JK entry form stays by category. Plan: drop the Firestore team lists (IAME `iameKartingTeams`, MECO
  `kartingTeams`) and use `championship_teams` there too. Scrutineers see public events of linked
  organisers, no date rule (unchanged).
- 2026-12-02 — Scrutiny forms warn (Stay / Leave) before leaving with unsaved changes; no
  warning on a Driver's submitted form (2026-12-03).
- 2026-11-30 — Scrutiny sheets (PDF/Excel): "Documentation OK" always ticked is correct (sheets are
  made only for approved entries); approved vehicle → every check item ticked; Chief Scrutineer /
  Technical Delegate boxes stay blank. JK sheets now (SC2: F4, Levitas, RE mirror their forms;
  touring unchanged); karting sheet later (SC3, user shares the official sheet).
- 2026-11-30 — Kart U15 helmet rule: age is worked out from `app_users.dob` on today's date (the app
  writes dob on every profile save; stored `app_users.age` is never updated and often stale). Stored
  age only when there is no dob; age 0 = unknown → normal helmet list. The age shown on the form
  uses the same rule. PG (9) unasked visuals KEPT (focus border brand blue, bigger checkboxes).
- 2026-11-30 — Scrutiny form rules (all 8 vehicle/kart/driver forms): C2a scrutineer MAY approve before
  the driver submits (scrutineers often fill it themselves) — no block. C2b unticked items allowed;
  add a "Check all" button that ticks every check item. C2c scrutineer signature MANDATORY to approve.
  C3 remarks stay mandatory before the Scrutiny OK switch (no change). C4 once approved (row `passed`
  = true) the driver can't modify anything, submitted or not; the scrutineer can still change
  anything. DS20 NO change: two-wheeler driver Submit stays not mandatory (car keeps its 8). C2c
  applies to the 5 vehicle forms (`kart_scrutiny_check.scruitneerSign`); on the 3 driver forms the
  DRIVER's signature (`driver_scrutiny.driverSignature`, drawn on the scrutineer's device at scrutiny)
  is "very very mandatory" before approving (user 2026-11-30). Normal save with OK off: no signature. C5 check
  lists: still open (organisers).
- 2026-11-30 — Scrutiny has NO reject state (C1/K14/DS16): an entry is pending or approved, only
  approved may race. Don't build a reject state for scrutiny forms.
- 2026-11-29 — VC1 column migration NOT now (user): run the coming events (1 IAME, 2 JK next month)
  on the current column mapping; migrate after them, when the prefill copy from previous events no
  longer matters (`prefill_vehicle_scrutiny_details` copies old columns within a championship +
  category; `prefill_driver_gear` copies gear from the driver's latest record). PDF/Excel must then
  be updated to the proper columns. Old 2W driver rows with wrong serials: not a problem, no cleanup.
  PG (9) driver scrutiny: A+B+D go ahead; DS13 duplicate gear check NOT added to kart/2W (adult stays
  as today); DS14 2W driver form writes each field to its own column (new data only).
- 2026-11-29 — PG (8): user keeps the new kart form visuals (red error borders on missing fields after
  Submit, outlined Save Draft, full-width Save Scrutiny Check). User wants V7 (vehicle fields such as
  turbo seal, default/min weight, CC saved into columns meant for other data) FIXED: first a full
  field→column list (task VC1), then a plan.
- 2026-11-29 — PG (8) vehicle + kart scrutiny forms: user approved groups A (safety, behaviour-neutral),
  B (behaviour-changing bug fixes) and D (look/consistency). B as proposed: V1 hub passes
  driverScrutinyID to one-make 4W + forms refuse to load/save when a needed id is null; K3/V8 "Scrutiny
  OK" value seeded from the saved row; V4 F4/1M4W allowed-car prefill only fills EMPTY fields (no
  overwrite, never "null", no delay); V6 2W stops writing spare_engine_number from the hidden field;
  K6 scrutinised_at written as UTC (existing rows not corrected). C (reject state, pass gates, remarks
  gate, read-only, check lists) NOT decided yet — keep current behaviour there. V7 column reuse stays.
- 2026-11-29 — PG (6)/(7) picks. **Sealing pages (sealing_search, karting_sealing + components,
  engine_seal_page, seal_summary) are parked — no work on them now**; their review items stay saved
  (task SL1). Scrutineer focus = scrutiny hub (`with_a_drop_page`, "Scrutiny Check"), then the vehicle
  and kart scrutiny forms. Hub lists entries by `status = 'approved'` (not `somOK`); unknown
  category_type shows a message and opens no form. Hub speed/refresh improvements only if behaviour
  stays the same. Sheet buttons get double-tap guards; weighment Cancel closes the sheet. No MultiPage
  for weighment: a race grid has at most 40 entries. Hub + weighment messages → `showAppMessage`.
  Profile: fix E1 (title), E2 (DOB picker cancel), E3 (fields empty before profile loads), C1 (Create
  Profile DOB). Support address = admin@ranbolt.com. P1: Delete Account shows "Account deleted" and
  logs out only after Firebase confirms the delete; on failure it shows an error and stays logged in.
- 2026-11-27 — All scrutineer work stays in this app; nothing scrutineer-side in the organiser web app.
  The `scrutineer` agent also owns the printable scrutiny sheet content (user supplies details).
- 2026-11-27 — Weight check screen (`lib/weight_check/`) is not used; delete it.

## Auth, roles, routing & profile

- 2026-11-29 (handover answers) — Past events with NULL `event_categories.category_type` are ignored:
  focus is current/future events only; the hub's "Category type not set" message there is accepted.
  Create Profile: title (salutation, saved to Firestore `title`) starts from the saved value like Edit
  Profile; the form waits for the user doc to load like Edit Profile (standard). DOB stays editable;
  when not re-picked the stored DOB is kept and shown.
  No "Log out" button on the Create Profile "Profile not loaded" card — "Try again" only (user).
- 2026-11-29 — **Account delete = delete the Firebase login only.** Nothing in Supabase is deleted and
  the Firestore `users` document is kept too (the empty `onUserDeleted` cloud function is fine — don't
  add a delete). Supersedes the "(and Firestore user doc)" wording of 2026-11-11.
  ↳ The older 2026-11-11 entry (incl. "suggest soft-delete/anonymisation, never row deletion") is in `archive/decisions-superseded.md`.
- 2026-11-27 — Scrutineer access (final): the Firebase role alone decides who is a scrutineer
  (`Scruitneer`); no temporary/driver-to-scrutineer switching. A scrutineer sees an organiser's public
  events only when linked in `organiser_users` with role `scrutiny` (managed in the organiser web app;
  read-only here). Someone who is both scrutineer and driver uses a separate login (email) for each.
  Everything else (splash, guards, scrutiny forms) unchanged. No new table; `roles` is only for
  organiser web pages. Scrutineer home middle tab → history page (later, task SH1).
- 2026-11-27 — Edit-profile back arrow must not send Scrutineers to the Driver events list — bug, fix it.
- 2026-11-27 — Public routes (no login): login, create account, forgot password, terms. Everything
  else requires auth. — D1.
  ↳ 2026-12-21: `/guest-events` (guest mode for App Review, task G1) is public too — see CLAUDE.md "Routing & access".
- ~~2026-11-11 — Edit-profile always writes `role: Driver`. Intentional.~~ Superseded 2026-11-27: a
  profile save must keep the user's existing role (Scrutineer stays Scrutineer); Driver only for users
  without a role (new signups). Note: the `role: Driver` write is in the first-time Create Profile form
  (`lib/authentication/edit_profile_auth_2/`, used by `auth_2_create_profile`), not the Edit Profile page.

## Push notifications

- 2026-12-25 — Notification history (user): one table `user_notifications`, rows kept as history (no auto-delete; app lists the last 90 days), same message can be sent again later from the same row. Race Day gets the list; summoning drivers is a later step.
- 2026-12-25 — Turning notifications on later (user): a driver who said no can turn them on from (1) a Profile row "Notifications On/Off", (2) a reminder after submitting an entry (only while off, at most once a day), (3) a closable Notice Board card (only while off, hidden 14 days once closed). Never ask on every app opening. Drivers only; hidden on iOS while `kIosPushEnabled` is false. Built on `migration_to_flutter`; everything stays there until iOS 1.0.4's review ends.
- 2026-12-23 — No Android notification channel ("Race updates") for now (user): notifications go to the default "Miscellaneous" channel (usually no pop-up banner).
- 2026-12-23 — Push rollout order (user): Google Play (Android) FIRST as 1.0.4 (14) (nothing released on Android after 1.0.3 (4)). iOS push prepared on local branch `ios-push-ready` (commit 167f50a: aps-environment entitlement, UIBackgroundModes remote-notification, `kIosPushEnabled = true`, tests) — merge into the working branch only after iOS 1.0.4's App Review ends, for iOS 1.0.5.
- 2026-12-20 — Push notifications (user): drivers only, nothing for scrutineers. First set: (1) new notice → drivers with an **approved** entry for that event, (2) registration approved, (3) vehicle or driver scrutiny turns OK, (4) scrutineer remarks added/changed. Results (5) + timetable later. **Supabase design (user 2026-12-20, replaces the first Firebase design):** triggers (schema `race_notify`) → pg_net → Edge Function `send-push` → FCM HTTP v1 with a Google service account (FCM-only role; free) → phone. Device tokens in locked `public.device_tokens` (RLS on, no policies), written only via Edge Function `register-device`, which verifies the Firebase ID token and maps `app_users.firebase_uid` → `id`. No Firestore rules/index changes and no Cloud Function. Live Firestore rules include a FlutterFlow `firebase@flutterflow.io` catch-all + final deny-all — repo `firebase/firestore.rules` now mirrors the console; never deploy rules from an old copy. Web push later (needs own hosting). Firebase is on Blaze. **Agents never deploy to Firebase (functions, rules, indexes) without the user's explicit confirmation each time.** Cost: FCM free; functions/Firestore reads well inside free tier.

## Releases, branches & stores

- 2026-12-23 — Release branch (user): `main` (GitHub default branch, created from f19fcc5) = what goes to the stores; store builds are made from `main`. Development stays on `migration_to_flutter` / side branches, brought into `main` from time to time.
- 2026-11-30 — App Store: iPhone only (no iPad). Account delete removes ONLY the Firebase login; the
  Supabase rows (app_users, registrations, results) are never deleted — needed to show race results
  (re-confirmed by the user).
- 2026-11-30 — Priorities: App Store release is TOP priority (next task). App Store code fixes A1, A2,
  A3, A7, A8 approved. Levitas Cup (onemake_4w) has NO turbo → no turbo row on its sheet. SC2
  homologation box (F4/Levitas) = HIGH PRIO, user's team decides; SC2 build parked until then.
- 2026-11-30 — Next target: store release. Web deployment + Play Store (app already live there) +
  App Store (new; needs Apple review readiness: permissions text, account deletion, etc.).
- 2026-11-30 — Demo/test events: an event is shown to tester accounts only when it is non-public AND
  belongs to the demo organiser (`app_version.demo_organiser_id`); testers are flagged by hand with
  Firestore `users.is_tester = true`. Never widen this to all non-public events (would leak real
  organisers' drafts to Apple's reviewer). User agreed 2026-11-30 (also for prod testing, E5).
- 2026-12-26 — Profile page restyle (user): navy `AppPage` header + photo card, rows in cards; for drivers AND scrutineers (shared page; other scrutineer screens still wait). Edit Profile in the same style afterwards, as a separate change once Profile is checked.
- 2026-12-26 — Back on Edit Profile returns to Profile (user), for drivers and scrutineers: header arrow, phone back and iOS
  swipe (`BackToProfile` in `edit_profile_view.dart`). Replaces the old targets (Events / scrutineer landing, R6).
  With unsaved changes it asks first, Stay / Leave, same question as the scrutiny forms (user).
- 2026-12-26 — Create Profile keeps its name rule: first and last name need at least 3 letters; one-letter last
  names are not allowed (user). Don't relax it. Edit Profile has no last name check and gets none (user).
- 2026-12-26 — Profile version text (`kProfileVersionText` in `user_profile_page/profile_view.dart`) goes up by one on
  every deploy with `dart run tool/bump_version_text.dart` (user; replaces editing it by hand, 2026-11-29). It shows that
  the latest build is live — don't replace it with package_info. Profile's "Terms of Service" row is now "Privacy Policy"
  (it always opened that page).
- 2026-11-27 — `migration_to_flutter` is the working branch; `flutterflow` only receives FlutterFlow exports.
- 2026-11-27 — iOS: develop on Windows, user builds/signs on their Mac in Xcode.
- 2026-11-26 — Web hosting after the FlutterFlow URL: not decided yet.

## Data, Supabase & timestamps

- 2026-12-07 — B3 follow-up (user, option 1): payment dates picked as a DATE only (IAME/MECO `paid_at`, `tyre_PaymentTime`) are stored as UTC midnight of the picked day (e.g. pick 1 Dec → `2026-12-01T00:00:00Z`), so every reader (app, organiser web, exports, SQL ::date) shows the picked day and re-saving doesn't shift it. Real moments (registered_at, created_at) stay exact instants via `supaSerializeInstant`.
- 2026-12-07 — B5 (user): engine seal page signature sheets — closing or "Clear" keeps the saved signature (replace only by drawing a new one), same as the scrutiny forms. B3 plan (b3-timestamp-plan.md) approved "OK all": option A (helper `supaSerializeInstant`, applied only at the 12 wrong timestamptz write sites; `supaSerialize<DateTime>` unchanged so DOB/date/timestamp-without-tz stay wall-clock); signup + sealing `created_at` go through the helper (not omitted); redundant INSERT-time `registered_at` writes left as is; old rows never corrected; record the release date of the fix (rows before it are 5h30 late) for the organiser team.
  ↳ The B5 part (engine seal signature sheets) belongs to Scrutiny & sealing too.
- 2026-12-07 — B1 answers (user): (a) `weightStatus` upper limit stays 9000 kg (doc says 5000; keep 9000). (c) `calculateAge` future DOB: no fix — both DOB pickers block future dates (`_dobLastDate`). (d) `getEntryNumbers`: old hard-coded ranges, unused, no Supabase function of that name (numbers come from RPC `get_available_entry_numbers_string`) — user asked whether it can be deleted. B3 (user): save the real local time of the user (India or Sri Lanka), not a time shifted by 5h30.
- 2026-11-27 — Supabase table security (RLS / auth bridge) is deferred; don't work on it until asked.
- 2026-11-26 — Supabase prod is read-only for agents; there is no dev project; all changes are
  proposed as SQL for the user to apply. — Only one (production) database.

## Testing

- 2026-11-27 — Testing split: qa-reviewer writes unit, component and a few integration/system tests
  with Supabase/Firebase faked (no agent testing against Supabase for now). The user does APK/web app
  testing with official test logins.
- 2026-11-27 — No separate test database (no Supabase Pro). Manual testing runs against production,
  using dedicated test accounts and a test event only. — D6.
- 2026-11-27 — Set up a local test ("sim") environment for quick testing (tasks E1, E2, E5–E7).
