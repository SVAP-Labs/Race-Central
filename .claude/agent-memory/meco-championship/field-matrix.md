# MECO entry form — field matrix

> **Changed 2026-12-22 (line numbers below for the events list and the Register sheet are the OLD code):** cards are in
> `user_events_list_page/event_cards.dart`, button actions and form parameters in `user_pages/event_actions.dart`.
> Register / Continue Registration show only from `eventRegStartDate` to `eventRegEndDate` (IST, both days included;
> `eventRegistrationOpen`). The sheet is drawn by `lib/components/register_sheet.dart`; its Register handler is
> `_register()`, unchanged: same fields, checks and insert.

Status: draft for user sign-off · built 2026-11-27 from code at 0b4ee9a · championships covered: MECO Meritus Cup,
Rotax – Indian National Karting Championship (RMC). Both use event type `Karting` and the same form.

File abbreviations:
- **EL** = `lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart`
- **SH** = `lib/pages/user_pages/meco_pages/event_registration_component/event_registration_component_widget.dart`
- **FW** = `lib/pages/user_pages/meco_pages/meco_registration/meco_registration_widget.dart`
- **FM** = `lib/pages/user_pages/meco_pages/meco_registration/meco_registration_model.dart`
- **API** = `lib/backend/api_requests/api_calls.dart`

## 1. Flow
1. **Events list** (EL). Loads a stream of `events` where `is_public = true`, ordered by `eventStartDate` (EL:62-72). There is no date filter (EL:197).
   The "Register for Event" button shows only while `eventRegEndDate >= now` (EL:538-544). Tapping it sets
   `FFAppState.userChoosenEvent = eventUid` (EL:548-552). If `eventType == 'Karting'` it opens the bottom sheet
   `EventRegistrationComponentWidget` (EL:594-631) with `pEventUD`, `pChmpshipID`, `pBanner`,
   `pLateFeeDate = evenLateFeeDate!` (EL:620), `eventpColour`, `eventpText`, `eventNote` (default '-') and `enableNote`.
2. **Sheet "Event Registration"** (SH). Loads `event_categories` where `event_id = pEventUD`, ordered by `category_order` asc
   (SH:75-83). The team list comes from Firestore `racingControl_appSupport` (single doc), field `kartingTeams` (SH:288-326).
   The user picks Entry Category and Team Name.
   - Cancel closes the sheet (SH:379-383).
   - Register (SH:422-572):
     - Duplicate check: `event_registrations` where driver_id = Firestore `users.supaBaseUID`, event_id and category (SH:424-440).
       If a row is found, the alert "You have already Registered for this category in the selected event." is shown (SH:441-461).
     - Otherwise a confirm dialog "Proceed to Register for the Event !!" (SH:463-489). On Confirm, a row is **inserted** into
       `event_registrations` (SH:491-502), then the alert "Registration form Created !!" is shown (SH:503-522).
     - Then `context.goNamed('mecoRegistration')` with eventID/driverID/category taken from the inserted row plus banner,
       lateFeeDate, colours, note and enableNote (SH:524-564). Cancelling the confirm dialog closes the sheet (SH:565-567).
3. **Resume path.** On the Registered Events tab, `event_registrations` is loaded where driver_id = supaBaseUID and
   isEventCompleted = false (EL:771-783). Each row shows something based on its status:
   - `approved`: the label "Registration Approved ! Check Race Tab !!", which does nothing (EL:1189-1210).
   - `submitted`: "View Registration". For Karting events it opens mecoRegistration with `pushNamed` (EL:1250-1400; Karting branch EL:1352-1390).
   - `rejected`: the label "Withdrew / Rejected", which does nothing (EL:1441-1460).
   - Any other status: "Continue Registration", visible while `eventRegEndDate >= now`. For Karting it opens mecoRegistration
     with `pushNamed` (Karting is the fallback branch, EL:1500-1652, EL:1606).
4. **Page `mecoRegistration`** (route `/mecoRegistration`, requireAuth, allowedRoles {Driver}; `lib/flutter_flow/nav/nav.dart:312-317`).
   - On load (FW:63-108): sets psBannerImage, calls RPC `get_available_entry_numbers_string` and stores the result in
     `psAvailableNumber` (FW:69-86), then calls RPC `get_category_numbers` and stores the result in `psallCategoryNumbers` (FW:89-107).
   - Text controllers are prefilled from the Firestore `users` doc (FW:110-161).
   - Page data: `event_registrations.querySingleRow` where driver_id, event_id and category match (FW:188-204). The row's
     `status` drives the buttons.
   - AppBar title "Event Entry Form". The back arrow goes to the events list (FW:249-262).
   - A 6-page `PageView` with swiping disabled (FW:361-365). Each page has Back and Next. When status is `pending_submission`,
     Next validates its own Form and saves. For any other status, Next only moves to the next page and saves nothing.
     - **P1 Basic info** (FW:367-1830, formKey3): shows the event, the applicant and the category/team. FMSCI licence input.
       Cancel goes to the events list (FW:1559-1565). "Save & Next" saves the licence (FW:1702-1746).
     - **P2 Competition number** (FW:1832-2660, formKey2): shows every category's number range. Option 1 and Option 2.
       Next saves the numbers (FW:2543-2592).
     - **P3 Address + emergency contact** (FW:2665-5765, formKey1). Next writes Firestore `users`, `app_users` and
       `event_registrations.applicant_city` (FW:5570-5689).
     - **P4 Entrant details** (FW:5768-7045, formKey4). Next saves the team manager fields (FW:6914-6959).
     - **P5 Entry fee payment** (FW:7049-10040, formKey5). Shows hard-coded bank details, a UPI QR and the fee from
       `event_categories`. Next saves the payment (FW:9807-9960).
     - **P6 Tyre fee payment + remarks** (FW:10042-12541, formKey6).
       - "Save" is shown only when status is `pending_submission` (FW:11981-12094).
       - The bottom button depends on status (FW:12166-12458):
         - `submitted`: an inert button "Your Form is Submitted - Under Review".
         - `approved`: an inert button "Registration Approved !!".
         - Any other status: "Submit". It asks "Event Registration  !!" / "Submit the form for Event Entry . No Further
           Modification Allowed !!", then updates the row (status `submitted`), shows "Successful !! / Entry Registered  !!"
           and does `goNamed(UserEventsListPage)`.

## 2. Fields
Required = enforced by the code (a validator, or a check before saving). The "Saved to" column shows Supabase unless it
names Firestore. "pend." means the save runs only when `status == 'pending_submission'`.

| # | Section | Label (as shown) | Widget type | Source / prefill | Required? | Validation (exact rule + message) | Default | Saved to (table.column) | Notes |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Sheet | Entry Category ("Select Category...") | FlutterFlowDropDown<String> (SH:203-233) | `event_categories.category_name` for the event, ordered by `category_order` (SH:76-83, 207-209) | No | none | null | event_registrations.category (insert SH:496) | Duplicate check SH:424-461. A null value removes the category filter, see Q2 |
| 2 | Sheet | Team Name ("Select Team...") | FlutterFlowDropDown<String> (SH:322-350) | Firestore `racingControl_appSupport.kartingTeams` (one global list) (SH:290, 325-326) | No | none | null | event_registrations.teamName (insert SH:499) | Shown read-only on P1 as "Entrant Team" (FW:1175-1223). Cannot be changed in the form |
| 3 | Sheet (hidden) | — | derived | Firestore `users.supaBaseUID` | — | — | '' if missing | event_registrations.driver_id (SH:493-494) | Column is a NOT NULL uuid |
| 4 | Sheet (hidden) | — | derived | `pEventUD` | — | — | — | event_registrations.event_id (SH:495) | |
| 5 | Sheet (hidden) | — | derived | client `getCurrentTimestamp` | — | — | — | event_registrations.registered_at (SH:497-498) | DB trigger `event_registrations_stamp_times` replaces it with `now()` on INSERT |
| 6 | Sheet (hidden) | — | constant | — | — | — | 'pending_submission' | event_registrations.status (SH:500) | |
| 7 | Sheet (hidden) | — | derived | `events.event_championship` (pChmpshipID) | — | — | — | event_registrations.championship_id (SH:501) | Used by the number RPC to lock numbers per championship |
| 8 | P1 | FMSCI License Number (heading "FMSCI RACING LICENSE NUMBER", hint "FMSCI License") | TextFormField (FW:1312-1528) | event_registrations.fmsci_licenseNumber (FW:1315-1317) | Yes | empty → "FMSCI License Number is required"; length < 3 → "Requires at least 3 characters." (FM:66-77) | row value | event_registrations.fmsci_licenseNumber = text or '-' (FW:1712-1730), pend. | Upper-cased by an input formatter on web only (FW:1510-1527) |
| 9 | P2 | RACING NUMBER OPTION - 1 ("Select...") | FlutterFlowDropDown<String> (FW:2186-2264) | options = `psAvailableNumber` from RPC `get_available_entry_numbers_string` (FW:2197-2198, 69-86); value = `entry_number` (FW:2192-2195) | Yes (silent) | `no1DropDownValue == null` → returns with no message (FW:2553-2556) | stored entry_number | event_registrations.entry_number = int.tryParse ?? 0 (FW:2557-2563), pend. | If the driver already holds a number for this category in the championship, the list has only that number (locked) |
| 10 | P2 | RACING NUMBER OPTION - 2 ("Select...") | FlutterFlowDropDown<String> (FW:2305-2360) | options = `psallCategoryNumbers` from RPC `get_category_numbers` (the whole range) (FW:2319-2320, 89-107); value = `entry_number_2` or '-' (FW:2311-2316) | No | none | '-' | event_registrations.entry_number_2 = (int.tryParse ?? 0).toString(), so "0" when not chosen (FW:2564-2568), pend. | Numbers already taken are not excluded |
| 11 | P2 (hidden) | — | derived | Option 1 value | — | — | — | Firestore users.prefferedEntryNumber (FW:2578-2583), pend. | Supabase `event_registrations.preferred_number_1` is not written |
| 12 | P3 Address | Door No , Address Lane (heading "Address Line 1") | TextFormField (FW:2872-3083) | Firestore users.address.addressLane (FW:112-113) | Yes | empty → "Door No , Address Lane is required" (FM:89-96) | prefill | Firestore users.address.addressLane (FW:5584-5588); app_users.address_lane_1 (FW:5628-5630), pend. | Title-cased on web |
| 13 | P3 Address | Street Address | TextFormField (FW:3101-3312) | users.address.streetLane (FW:116-117) | Yes | empty → "Street Address is required" (FM:102-109) | prefill | users.address.streetLane; app_users.address_lane_2 (FW:5589-5591, 5631-5633), pend. | Title-cased on web |
| 14 | P3 Address | City | TextFormField (FW:3330-3540) | users.address.city (FW:120-121) | Yes | empty → "City is required" (FM:115-121) | prefill | users.address.city; app_users.city; **event_registrations.applicant_city** (FW:5592-5594, 5634-5636, 5668-5680), pend. | Upper-cased on web. applicant_city feeds the entry-list view |
| 15 | P3 Address | State/Region | TextFormField (FW:3558-3771) | users.address.state (FW:124-125) | Yes | empty → "State/Region is required" (FM:128-135) | prefill | users.address.state; app_users.state (FW:5595-5597, 5637-5639), pend. | Upper-cased on web |
| 16 | P3 Address | Postal/Zip Code | TextFormField, `TextInputType.number` (FW:3789-3984) | users.address.pincode (FW:128-129) | Yes | empty → "Postal/Zip Code is required" (FM:142-149) | prefill | users.address.pincode; app_users.zipcode (FW:5598-5600, 5640-5642), pend. | No format or length check |
| 17 | P3 Address | Country ("Select...") | FlutterFlowDropDown ['INDIA','OTHERS'] (FW:3989-4050) | users.address.country, else 'INDIA' (FW:3997-4004) | — | none | 'INDIA' | users.address.country; app_users.country = the dropdown value, unless OTHERS (FW:5601-5607, 5643-5649), pend. | A stored country that is not in the list (e.g. "India") becomes a value outside the options |
| 18 | P3 Address | Enter Country | TextFormField, shown only if dropdown == 'OTHERS' (FW:4078-4274) | users.address.country (FW:132-133) | No | no validator assigned (FM:154-158) | prefill | users.address.country / app_users.country when OTHERS (FW:5601-5607, 5643-5649), pend. | OTHERS with an empty box saves '' |
| 19 | P3 Emergency | Name | TextFormField (FW:4365-4577) | users.eventEmegencyDetails.emergencyName (FW:136-137) | Yes | empty → "Emergency Contact Person Name is required" (FM:164-171) | prefill | users.eventEmegencyDetails.emergencyName; app_users.emergy_name (FW:5612-5614, 5650-5652), pend. | Upper-cased on web |
| 20 | P3 Emergency | Relationship - Father/Mother/Guardian | TextFormField (FW:4595-4808) | users.eventEmegencyDetails.relationship (FW:140-141) | Yes | empty → "Relationship - Father/Mother/Guardian is required" (FM:178-185) | prefill | …relationship; app_users.emergy_relation (FW:5617-5619, 5653-5655), pend. | Upper-cased on web |
| 21 | P3 Emergency | Code (hint "+91") | TextFormField, maxLength 5 (FW:4828-4993) | the part of emergencyPhone before the first '-' (FW:144-151) | Yes | empty → "Code is required" (FM:191-197) | '+91' if empty | combined into #22 | |
| 22 | P3 Emergency | Contact Number | TextFormField (FW:5012-5205) | the part of emergencyPhone after the last '-' (FW:153-157) | Yes | empty → "Emergency Contact Number is required" (FM:204-211) | prefill | users.eventEmegencyDetails.emergencyPhone and app_users.emergy_contact = "`<code>-<number>`" (FW:5615-5616, 5656-5657), pend. | No digit or length check |
| 23 | P3 Emergency | Email ID | TextFormField (FW:5224-5416) | users.eventEmegencyDetails.emergencyEmail (FW:159-160) | Yes | empty → "Emergency Contact email ID is required"; regex `kTextValidatorEmailRegex` → "Enter vaild e-mail Address" (FM:218-228) | prefill | …emergencyEmail; app_users.emergy_email (FW:5620-5622, 5658-5660), pend. | |
| 24 | P4 Entrant | Name Of Entrant / Team Manager | TextFormField (FW:5855-6076) | event_registrations.teamManager (FW:5857-5861) | Yes | empty → "Name Of Entrant / Team Manager is required" (FM:235-242) | row value | event_registrations.teamManager (FW:6924-6949), pend. | Title-cased on web |
| 25 | P4 Entrant | Mobile Number Of Entrant / Team | TextFormField, number keyboard (FW:6090-6295) | event_registrations.teamMangerPhone (FW:6092-6095) | Yes | empty → "Mobile Number Of Entrant / Team  is required" (FM:248-255) | row value | event_registrations.teamMangerPhone, pend. | No format check |
| 26 | P4 Entrant | Email Address Of Entrant / Team | TextFormField (FW:6308-6510) | event_registrations.team_email (FW:6310-6314) | Yes | empty → "Email Address Of Entrant / Team is required"; regex → "Enter Valid e-mail ID" (FM:261-271) | row value | event_registrations.team_email, pend. | |
| 27 | P4 Entrant | 2026 FMSCI LICENCE Number Of Entrant / Team | TextFormField (FW:6523-6745) | event_registrations.team_fmsciLicense (FW:6525-6528) | Yes | empty → "2026 FMSCI LICENCE # of the Number Of Enterant / Team is required"; < 3 chars → "Requires at least 3 characters." (FM:277-288) | row value | event_registrations.team_fmsciLicense, pend. | The year "2026" is hard-coded in the label and the message |
| 28 | P5 Entry fee | Payment Mode ("Select Payment Mode ...") | FlutterFlowDropDown ['Bank Transfer','UPI Payment'] (FW:8691-8748) | event_registrations.payment_mode, else '-' (FW:8695-8700) | Yes | not null/''/'-', otherwise snackbar "Choose Payment Mode and Amount Paid !!" (FW:9851-9858, 9913-9918). Its null check "Select Payment Mode" (FW:9820-9845) can never fire | '-' | event_registrations.payment_mode (FW:9875-9876), pend. | |
| 29 | P5 Entry fee | Date of Transaction - For Entry Fee | date picker icon + text (FW:8833-8995); range 1900..today | `paid_at`, copied to psFeeTransDate by P1 Next (FW:1628-1633, 1731-1736) | Yes | psFeeTransDate or datePicked1 must be set, otherwise "Fee Transcation Date Not Selected!!" (FW:9847-9850, 9935-9941) | — | event_registrations.paid_at = datePicked1 ?? psFeeTransDate (FW:9877-9884), pend. | Cancelling the picker sets an already-picked date back to "now" (FW:8985-8991) |
| 30 | P5 Entry fee | Amount Paid – standard fee | FlutterFlowRadioButton, options [entry_fee!] (FW:9213-9310) | event_categories.entry_fee for this category (FW:9168-9207); value = payment_amount or '0' | Yes (one of #30/#31) | enabled only while now < lateFeeDate (FW:9218-9225); needs early or late not null/''/'0' (FW:9860-9871) | '0' | event_registrations.payment_amount = early value if now < lateFeeDate (FW:9889-9896), pend. | Saves the fee **text** (e.g. "INR 29,500") |
| 31 | P5 Entry fee | Amount Paid – late fee | FlutterFlowRadioButton, options [late_entry_fee!] (FW:9313-9410) | event_categories.late_entry_fee | Yes (one of #30/#31) | enabled only while now ≥ lateFeeDate (FW:9318-9325) | '0' | event_registrations.payment_amount = late value if now ≥ lateFeeDate (FW:9889-9896), pend. | |
| 32 | P5 Entry fee | UTR Reference (heading "UTR Number - For Fee Payment ", hint "Transcation Reference Number") | TextFormField (FW:9457-9638) | event_registrations.payment_reference (FW:9459-9463) | Yes | empty → "UTR Reference is required" (FM:305-312) | row value | event_registrations.payment_reference (FW:9885-9888), pend. | Upper-cased on web |
| 33 | P6 Tyre fee | Payable: `<tyre_fee>` (Inclusive of GST) | FlutterFlowRadioButton, options [tyre_fee!] (FW:10929-11011) | event_categories.tyre_fee (FW:10663-10701); value = tyre_amount or '-' (FW:10938-10942) | Yes | not null/''/'-' (FW:12017-12023, 12330-12336) | '-' | event_registrations.tyre_amount (Save FW:12040-12041; Submit FW:12394-12395) | Saves the fee text. "- For 2 Set Tyres" is shown for JuniorMAX/SeniorMAX (FW:10878-10893) |
| 34 | P6 Tyre fee | Payment Mode ("Select Payment Mode ...") | FlutterFlowDropDown ['Bank Transfer','UPI Payment'] (FW:11159-11216) | event_registrations.tyre_paymentMode, else '-' (FW:11163-11168) | Yes | not null/''/'-' (FW:12000-12007, 12313-12320); the null-return (FW:11996-11999, 12308-12311) is dead | '-' | event_registrations.tyre_paymentMode (FW:12028-12029, 12375-12376) | |
| 35 | P6 Tyre fee | Date of Transaction - For Tyre Payment | date picker (FW:11301-11463) | `tyre_PaymentTime`, copied to psTyreTransDate by P1 Next | Yes | psTyreTransDate or datePicked2 (FW:12009-12015, 12322-12328) | — | event_registrations.tyre_PaymentTime (FW:12032-12039, 12381-12388) | Same picker-cancel quirk as #29 |
| 36 | P6 Tyre fee | Tyre Payment UTR Reference (heading "UTR Number - For Tyre Payment ") | TextFormField (FW:11511-11692) | event_registrations.typre_paymentUTR (FW:11513-11517) | Yes | empty → "UTR Reference is required" (FM:326-332) | row value | event_registrations.typre_paymentUTR (FW:12030-12031, 12377-12380) | Column name typo `typre` (in the DB) |
| 37 | P6 | Remarks to SOM (hint "Remarks ") | TextFormField (FW:11714-11898) | event_registrations.driverRemarks (FW:11716-11720) | No | no validator (FM:334-337) | row value | event_registrations.driverRemarks = text (Save FW:12042-12043). **Submit writes the stored row value instead (FW:12396-12398)** | See quirk Q1 |
| 38 | P6 Submit (hidden) | — | constant | — | — | — | 'submitted' | event_registrations.status (FW:12389) | The trigger that seeds race_results fires only on 'approved' |
| 39 | P6 Submit (hidden) | — | derived | client `getCurrentTimestamp` | — | — | — | event_registrations.registered_at (FW:12390-12393) | Replaces the creation time with the submit time (the UPDATE trigger does not touch it) |

**Display-only items (not saved):**
- P1 event card from `events` by event_uid (FW:410-641): name, start–end date, location.
- P1 applicant card from Firestore `users` (FW:718-1000): display name, date of birth, `cuurentAge`, email,
  `emergencyContact` and `bloodGroup`.
- P1 shows "Competing Category" from `row.category` (FW:1089-1138) and "Entrant Team" from `row.teamName` (FW:1175-1223).
- P2 shows the "`<name>` : Range from `<min>` to `<max>` only*" line for **every** category of the event (FW:1920-1990), and
  the heading "Choice of Preference of Number - `<category>`" (FW:2105).
- P5 and P6 show the event note when `enableNote ?? true` (FW:8581-8605, 11049-11072).

**Count: 39 rows** (31 user inputs + 8 hidden/derived values).

## 3. Category-dependent behaviour
- **Category list.** Comes from `event_categories` for each event (SH:76-83). Nothing in the code is MECO-specific about
  which categories are offered.
- **Number ranges.** From `event_categories.start_number_min/max`.
  - Option 1, RPC `get_available_entry_numbers_string(p_event_id, p_category_name, p_driver_id)`:
    1. If this driver already has an `entry_number` for the **same category in the same championship** (status
       pending_submission/submitted/approved), the RPC returns only that number (locked).
    2. Otherwise it returns min..max minus the numbers held by other drivers in the same category, in this event or in the
       same championship, with those statuses.
    3. If the category has no range, it returns an empty list.
  - Option 2, RPC `get_category_numbers` (SECURITY DEFINER): returns the full min..max list with nothing excluded.
  - Both lists are loaded once when the page opens (FW:63-108).
- **Fees.** `entry_fee`, `late_entry_fee` and `tyre_fee` are free text per event category (FW:8236-8509, 9168-9410,
  10663-10842).
  - Standard vs late fee is decided by the event's `evenLateFeeDate` compared with "now" at the moment of saving
    (FW:9219-9221, 9319-9321, 9890-9892).
- **Tyre text.** "- For 2 Set Tyres" is shown only when `category == 'JuniorMAX' || category == 'SeniorMAX'` (an exact,
  case-sensitive match) (FW:10878-10893). So it shows for RMC JuniorMAX/SeniorMAX and Meritus SeniorMAX, and not for
  OK-Junior, Micro or Mini, nor for legacy spellings such as "SeniorMax" or "Senior".
- **OK-Junior vs Micro/Mini/Senior text.** This exists only in **dead code**: inside `if (false)` (FW:7667-8200) are
  "For Micro, Mini & Senior" (FW:7727) and "For OK-Junior" (FW:7980), with fees from Firestore
  `mecoKarting_Support.mecoKartingPayment[0..3]`. They never render.
- **Not used.** `event_categories.min_age`, `max_age`, `min_weight`, `max_weight`, `noTeamName`, `lot_CompNumber`,
  `hasRookieCategory` and `category_type` are never read by the MECO flow (grep count 0 in FW/SH). There are no age or weight
  checks.
- **Config snapshot** (query Q-C below, 2026-11-27):
  - RMC events: MicroMAX 1-50, MiniMAX 51-99, JuniorMAX 101-150, SeniorMAX 151-199. Tyre fee is double for JuniorMAX and SeniorMAX.
  - Meritus 2026-05-06: MicroMax 1-25, MiniMax 26-50, OK-Junior 51-70, SeniorMax 71-99, all with `category_order` 0.
  - Meritus 2026-06-06: Micro, Mini, Junior, Senior (legacy names).
  - Two Meritus events have no `event_categories` rows.
  - Three Meritus events have no `evenLateFeeDate`.
  - Messy names are known and accepted. They matter here only because the "2 Set Tyres" check, the entry-list category
    grouping and the null-asserts depend on the data.

## 4. Supabase reads & writes
| Step | Operation | Table / RPC / API call | Columns / params | file:line |
|---|---|---|---|---|
| Events list | stream | events | is_public = true, order eventStartDate | EL:62-72 |
| Registered tab | select | event_registrations | driver_id = supaBaseUID, isEventCompleted = false | EL:771-783 |
| Registered tab | select | events | event_uid (to branch on eventType) | EL:1267-1275, 1523-1528 |
| Sheet | select | event_categories | event_id, order category_order | SH:76-83 |
| Sheet | Firestore read | racingControl_appSupport (single) | kartingTeams | SH:290-326 |
| Sheet Register | select | event_registrations | driver_id, event_id, category (eqOrNull) | SH:424-440 |
| Sheet Confirm | **insert** | event_registrations | driver_id, event_id, category, registered_at, teamName, status='pending_submission', championship_id | SH:491-502 |
| Form load | RPC (REST POST) | `get_available_entry_numbers_string` via `GetUniqueEntryNumberCall` | p_event_id, p_driver_id, p_category_name | FW:69-86; API:316-352 |
| Form load | RPC (REST POST) | `get_category_numbers` via `GetcategorynumbersCall` | p_event_id, p_category_name → `$.*.generated_number` | FW:89-107; API:280-314 |
| Form | select single | event_registrations | driver_id, event_id, category | FW:188-204 |
| Form | select (×2) | events | event_uid (banner container: result unused; info card) | FW:299-305, 410-416 |
| P1 | Firestore read (unused) | racingControl_appSupport | — | FW:1019-1052 |
| P2 | select | event_categories | event_id, order category_order | FW:1840-1848 |
| P5/P6 | select (×3) | event_categories | event_id, category_name | FW:8236-8246, 9168-9179, 10663-10673 |
| P1 Save & Next | update by id | event_registrations | fmsci_licenseNumber | FW:1712-1730 |
| P2 Next | update by id | event_registrations | entry_number (int), entry_number_2 (text) | FW:2557-2576 |
| P2 Next | Firestore update | users (current) | prefferedEntryNumber | FW:2578-2583 |
| P3 Next | Firestore update | users (current) | address{addressLane, streetLane, city, state, pincode, country}, eventEmegencyDetails{emergencyName, emergencyPhone, relationship, emergencyEmail} | FW:5581-5625 |
| P3 Next | update by id = driverID | app_users | address_lane_1, address_lane_2, city, state, zipcode, country, emergy_name, emergy_relation, emergy_contact, emergy_email | FW:5626-5667 |
| P3 Next | update by id | event_registrations | applicant_city | FW:5668-5680 |
| P4 Next | update by id | event_registrations | teamManager, team_email, teamMangerPhone, team_fmsciLicense | FW:6924-6949 |
| P5 Next | update by id | event_registrations | payment_mode, paid_at, payment_reference, payment_amount | FW:9872-9904 |
| P6 Save | update by id | event_registrations | tyre_paymentMode, typre_paymentUTR, tyre_PaymentTime, tyre_amount, driverRemarks (text box) | FW:12025-12051 |
| P6 Submit | update by id | event_registrations | tyre_paymentMode, typre_paymentUTR, tyre_PaymentTime, status='submitted', registered_at=now, tyre_amount, driverRemarks (stored row value) | FW:12372-12406 |
| DB side effects | triggers | event_registrations | `event_registrations_stamp_times` (INSERT: registered_at := now()); `trg_entry_number_sync` (entry_number change → race_results.entry_number); `trg_seed_race_results_on_approval` (only on → 'approved') | catalog query Q-T |

Queries used (read-only):
- Q-R: `pg_get_functiondef` for the two RPCs.
- Q-T: `pg_trigger` and `pg_get_functiondef` for `event_registrations`.
- Q-C: `events ⨝ race_championship ⨝ event_categories where "eventType"='Karting'` (configuration columns only).
- `information_schema.columns` for event_registrations, event_categories and events.
- `pg_indexes`: there is no unique index on entry_number. The only indexes are the pkey and event_id.

## 5. Storage uploads
None. The MECO flow uploads no files: there is no Storage call in SH or FW, and `attachmentLink` is not written. Two images
are bundled assets: `assets/images/0z3zA2ubTOTZpJyBbsnXd5a5StcAA_zeimage_1773644470733_ENTRY_FEE_PAYMENT_-_QR_CODE.jpeg`
(FW:7623) and `assets/images/tyre_QRCode.png` (FW:10615). The banner is a network image (FW:336-345).

## 6. Outputs
These are traced in this repo only. The organiser web app (shared DB) surely reads more, but it can't be traced from here.
- **Driver entry list:** `of_entry_list_page_widget.dart:63-77` reads `event_registrations` where somOK=true, event_id and
  category, and shows entryNumber and teamName.
- **Scrutineer list:** `with_a_drop_page_widget.dart:66-92` filters event_id, somOK=true, teamName, isScrutineerOK and
  category, ordered by entry_number. It shows entryNumber and teamName.
- **Kart driver scrutiny:** `kart_driver_scrutinycheck_widget.dart:68-76, 198, 277, 527` reads the registration by id:
  category, entryNumber, driverId.
- **Kart vehicle scrutiny:** `kart_scrutinycheck_widget.dart:185-187, 261, 321, 502` reads entryNumber, category, teamName.
- **Scrutiny sheet PDF/Excel:** `generate_scrutiny_sheet_pdf.dart:48, 145-186` and `generate_scrutiny_sheet_excel.dart:56,
  133-151` read entry_number and category (the short code in brackets if present).
- **Entry-list PDFs** (`generate_full_event_entry_list.dart`, `generate_team_wise_entry_list.dart`):
  - Source is the view `view_pdf_entry_lists`, which exposes category, entry_number, teamName, fmsci_licenseNumber,
    applicant_city AS city, app_users.name, bloodGroup and status.
  - Grouped by UPPER(category) and ordered by `event_categories.category_order`.
  - They are called only from the legacy `s_o_m_pages/sporting_s_o_m` (L672, L722), so a Driver or Scrutineer never
    triggers them in this app.
- **Race results:** `entry_number` is copied to `race_results` by a trigger. A row is seeded when the organiser sets
  'approved'.
- **Not used for MECO:** `custom_code/actions/preview_button.dart`, which is called only by the JK form.

## 7. Shared-section candidates
These are observations only.
- **Category + team pick and duplicate check + insert:** #1-#7. Same pattern as the other sheets; to be compared with IAME/JK.
- **Driver licence:** #8 (FMSCI licence, min 3, upper-case).
- **Number preference:** #9-#11 (two RPCs, Option 1 locked/available, Option 2 full range).
- **Address block:** #12-#18. It writes both Firestore `users` and `app_users`, which makes it a strong shared candidate.
- **Emergency contact block:** #19-#23 (code-number join, email regex).
- **Entrant / team manager block:** #24-#27.
- **Payment block:** #28-#32 (mode, date, standard/late amount, UTR) and #33-#36 (tyre: mode, date, amount, UTR). These two
  are near-identical, so one widget used twice is possible. The bank details and QR are hard-coded per block.
- **Remarks + submit/status buttons:** #37-#39 and the status-driven Next/Save/Submit pattern used on every page.

## 8. Quirks & suspected bugs
These are observations only; nothing has been fixed.
1. **Remarks lost on Submit.** Submit writes `driverRemarks` from the stored row, not from the text box (FW:12396-12398).
   Text typed into "Remarks to SOM" and submitted without first pressing Save is dropped.
2. **Category not required in the sheet** (SH:203-233). If no category is picked:
   - The duplicate query's `eqOrNull('category', null)` drops the category filter, so any existing registration of this
     driver for the event triggers the "already Registered" alert.
   - Otherwise the insert sends `category: null` into a NOT NULL column and fails with no message.
   - Events with no `event_categories` rows give an empty dropdown.
3. **Number allocation is advisory only.**
   - Option 2 lists the whole range, including taken numbers.
   - Option 1 availability is computed once at page load.
   - There is no unique constraint on entry_number, so two drivers can save the same number.
   - entry_number_2 is saved as the string "0" when it is not chosen.
   - An Option 1 null fails silently (FW:2553-2556).
4. **Null-asserts that depend on config.** These would crash or not render:
   - `evenLateFeeDate!` when opening the sheet (EL:620) and in the fee logic (FW:9221, 9321, 9892).
   - `entryFee!` / `lateEntryFee!` / `tyreFee!` (FW:9216, 9316, 10932).
   - `currentUserDocument!` in initState (FW:144-157) on a cold load or deep link.
   - Three Meritus events have a null `evenLateFeeDate`.
5. **Upper/title-casing differs by platform.** It is applied by an input formatter only `if (!isAndroid && !isiOS)`, i.e.
   on web (e.g. FW:1510-1527, 9624-9638). The same input is stored with different casing on web and on mobile.
6. **A rejected registration can be resubmitted.** The final button's else-branch (FW:12297-12458) shows Submit for any
   status other than submitted/approved, including `rejected`. The list does not offer that path (EL:1441-1460), but the
   route is reachable directly.
7. **registered_at is overwritten on Submit** (FW:12390-12393). The creation time set by the insert trigger is lost.
8. **Amounts are stored as display text** ("INR 29,500"), not numbers: payment_amount (#30/#31) and tyre_amount (#33).
9. **Dead code and unused work:**
   - `if (false)` fee block with Firestore `mecoKarting_Support` (FW:7667) and an amount radio (FW:9028).
   - The `events` query for the banner container has an unused result (FW:299).
   - The Firestore `racingControl_appSupport` read on P1 is unused (FW:1019).
   - The sheet's `formKey` is unused (SH model:16).
   - The payment-mode `== null` checks can never fire because of the '-' default (FW:9820, 11996, 12308).
10. **Picker cancel.** Cancelling a date picker after a date was picked resets that date to now (FW:8985-8991, 11453-11459).
11. **Hard-coded content:**
    - Bank details "MECO MOTORSPORTS PVT LTD" SBI (FW:7136-7476) and "MECO RACING PVT LTD" Yes Bank (FW:10129-10468).
    - QR images, shared by both championships.
    - "2026" in the entrant licence label and message (#27).
    - "(Inclusive of 18% GST)" text.
12. **Typos:**
    - In UI strings: "Transcation" (hint and snackbar), "vaild", "Enterant".
    - In persisted names, which must not be renamed: `typre_paymentUTR`, `teamMangerPhone`, `emergy_*`,
      `prefferedEntryNumber`, `eventEmegencyDetails`, `cuurentAge`.
13. **Data spread across two stores.** The address and emergency contact are saved to both Firestore `users` and
    `app_users`. The preferred number goes to Firestore only; `event_registrations.preferred_number_1` is never written.
14. **Weak validation and fixed values:**
    - The team list is one global Firestore list, not per championship, and the team can't be edited after the sheet.
    - "Enter Country" has no validator.
    - Zip, mobile and emergency number have no format checks.
    - The emergency phone is split on '-', so a stored number without '-' fills both the code and the number boxes.
15. **Inputs stay editable for submitted/approved rows**, but nothing is saved (Next only navigates). Editing gives no
    feedback.

## 9. Open questions for the user
1. Should "Remarks to SOM" typed before Submit be saved (Q1), or is Save-then-Submit the intended flow?
2. Should Entry Category be mandatory in the sheet? It isn't today.
3. Option 2: should it exclude numbers that are taken? Is "0" acceptable for "no second choice"?
4. "- For 2 Set Tyres": is it right for Meritus SeniorMAX? Should OK-Junior show it?
5. Should a `rejected` registration be able to resubmit through the form?
6. Are the hard-coded bank accounts and QR codes correct for **both** Meritus and RMC events?
7. Should the form cope with an event that has no late-fee date (some Meritus events), or is that always set for live events?
8. `min_age`, `max_age` and `min_weight` exist on some Meritus categories but are never checked. Is that intended?
9. Does the organiser web app rely on `preferred_number_1`, `applicant_city`, `driverRemarks` or the original
   `registered_at`? This affects which quirks are safe to keep when refactoring.
