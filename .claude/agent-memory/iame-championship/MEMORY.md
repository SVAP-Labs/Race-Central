# iame-championship knowledge
Short, dated facts. No personal data. Correct or delete wrong entries.

## Organiser and championships (user-confirmed 2026-11-27)
- Organiser: **RA Motorsports**.
- **IAME Series India** (`race_championship` "IAME SERIES", chship_id 7f5750bb-…). Event categories: IAME X30
  MINI U10, IAME X30 MINI, IAME X30 JUNIOR, IAME X30 SENIOR. No rows in `championship_categories` (set per event).
- **IAME Winter Cup** — `race_championship` "IAME SERIES - WINTER 2026" (`org_code` IAMEWIN,
  chship_id 8907ce54-…). Categories: **Mini U10, Mini, Junior, Senior** (`category_type` karting).
- 2026-11-27 counts: 1 event each. Number ranges both: Mini U10/Mini 1-99, Junior 101-199, Senior 201-299.

## App flow (verified from code 2026-11-27, sha 0b4ee9a — details in field-matrix.md)
- Event type `Karting_IAME` → bottom sheet `iame_event_registration` (category + team, insert
  `pending_submission`) → page `iame_registration` (6-page PageView: basic/FMSCI, numbers, address+emergency,
  entrant, medical declaration, payment+submit). Re-entry from Registered Events tab.
- `upload_document` component is NOT used anywhere (dead code). Live flow uploads payment proof inline on the
  payment page (image only) and does **not** use `isUrlPDF` (B1b only affects the dead component).
- Team list: Firestore `racingControl_appSupport.iameKartingTeams` (global, not per event).
- Number RPCs: `get_available_entry_numbers_string` (option 1; locks to driver's existing number in
  championship+category) and `get_category_numbers` (option 2; full range).
- Writes: `event_registrations` (insert + per-page updates), Firestore `users` (address, emergency,
  prefferedEntryNumber), `app_users` (address/emergency). Storage: public bucket `iame_bucket`, key
  `iame_bucket/entry_documents/<µs>.<ext>` (bucket name repeated in key).
- Hard-coded in form: payment_amount '29200', RA Motorsports bank/UPI details, asset QR; event `PaymentQR` unused.
- Scrutiny: karting → kart driver scrutiny + kart vehicle scrutiny + karting sealing (see `scrutineer`).

## User answers (2026-11-27)
- Number rule: as MECO — reserved in the first event, reused in later events of the championship.
- Payment: one account, hard-coded (keep). `payment_amount` 29200 is a bug → task B4 (entry/late + tyre + fuel).
- Payment-proof image upload is mandatory (live, inline). Declaration stays pre-ticked. Medical answer to be
  stored later (needs column). Series India R5 closed; Winter Cup starting — its fee config must be complete.

## Step 1 fixes verified (2026-11-28, uncommitted) — see field-matrix §10
- payment_amount = Total Payable (Winter Cup 29,200 until 19 Dec, 38,050 from 20 Dec); medical_disclosure column now
  written on P4; registered_at UTC on submit; case normalised at save; rejected entries can't re-submit.
- DB: trigger `event_registrations_stamp_times` is BEFORE INSERT OR UPDATE but only stamps registered_at on INSERT.
- Winter Cup live 2026-11-28: 8 entries (Junior 5, Senior 3); `events.evenLateFeeDate` is type date.

## IA1 view-only brief facts (2026-11-29, uncommitted code)
- `iame_registration_widget.dart` (~10.1k lines) gets the row from a FutureBuilder at build top (`iameRegistrationEventRegistrationsRow`, re-queried every build). Pages 1-5 already render plain "Next" (no write) when status != pending_submission, "Save & Next" otherwise; all DB writes are only in Save/Submit buttons (no onChanged/blur writes). Declaration checkbox lock at ~9497. FlutterFlowDropDown has `disabled`; FlutterFlowRadioButton disabled via onChanged null. Page-6 upload button is hidden only when status == 'submitted' (~9290).

## Verified 2026-11-29 (uncommitted): refuse approved/rejected, page-3 guard, shared helpers, C7
- Form page refuses approved+rejected (widget ~261, `_refuseEntry`); page-3 save guarded (~5347, try/catch ~5470); helpers forward to `registration_form_helpers.dart`. No other IAME diff.
- C7: scrutiny/home choice reads `event_categories.category_type`. Winter Cup cats (Mini U10/Mini/Junior/Senior) = 'karting'. Series India "IAME X30 *" event cats have type NULL (was also unmatched before: no championship_categories rows). `previewButton` is only called from the JK form.

## B2 racing-number check (2026-12-07, sha 8ecb7d2)
- IAME stores unpicked option 2 as '0' (widget ~2658-2661) and never writes entry_number_3 (NULL; column no default) -> conflicts with decision "unchosen = '-'". RPC logic as in field-matrix §3 (verified via pg_get_functiondef); lock/exclusion filter statuses pending_submission/submitted/approved, same category name; empty list -> message at widget ~2646.

## Open
- Field matrix (S0): `field-matrix.md` built 2026-11-27 (draft, 43 rows) — awaiting user sign-off and answers to
  its §9 open questions.

## PG/DS8 kart driver scrutiny verdict (2026-11-29, uncommitted)
- Helmet U15 rule now from `app_users.age` only (null -> normal list). Winter Cup data: 8 regs, 0 NULL age, 0 missing app_users, 4 under 15 (Mini/Junior). Rule age<15 is fine for IAME (Mini U10/Mini always U15; Junior/Senior mixed by actual age).
- 2026-12-22 Drivers see Winter Cup events only after entering code `IAMEWIN` (`race_championship.org_code`) or when registered; IAME SERIES has no org_code = shown to everyone. Guest page shows all public events.

## UP1 I1 payment proof (2026-12-23, switch verified OK, uncommitted)
- Page 6 uses `AppFileUpload` + `kIamePaymentProofUpload`; model `paymentProofRemoved` affects only preview + Submit gate. Save/Submit `attachmentLink` still `new upload else stored` (Remove never writes ''). Same bucket/path/quality.
- Approved changes (user): one picture, Remove while editable (form only), replace notice. Late upload after Back is kept. Pinned by `test/unit/pages/iame_upload_spot_test.dart`.
