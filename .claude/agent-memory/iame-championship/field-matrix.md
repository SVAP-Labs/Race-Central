# IAME entry form — field matrix

> **Changed 2026-12-22 (line numbers below for the events list and the Register sheet are the OLD code):** cards are in
> `user_events_list_page/event_cards.dart`, button actions and form parameters in `user_pages/event_actions.dart`.
> Register / Continue Registration show only from `eventRegStartDate` to `eventRegEndDate` (IST, both days included;
> `eventRegistrationOpen`). The sheet is drawn by `lib/components/register_sheet.dart`; its Register handler is
> `_register()`, unchanged: same fields, checks and insert.

Status: draft for user sign-off · built 2026-11-27 from code at 0b4ee9a · championships covered: IAME Series India
(`race_championship` "IAME SERIES"; categories IAME X30 MINI U10 / MINI / JUNIOR / SENIOR) and IAME Winter Cup
("IAME SERIES - WINTER 2026", org_code IAMEWIN; categories Mini U10 / Mini / Junior / Senior). Both use event type
`Karting_IAME` and the same form; nothing in the code branches by championship.

Path abbreviations: **EL** = `lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart`,
**ES** = `lib/pages/user_pages/iame_pages/iame_event_registration/iame_event_registration_widget.dart`,
**RW** = `lib/pages/user_pages/iame_pages/iame_registration/iame_registration_widget.dart`,
**RM** = `.../iame_registration/iame_registration_model.dart`,
**UD** = `lib/pages/user_pages/iame_pages/upload_document/upload_document_widget.dart`.

## 1. Flow
1. **Events list → Register** (EL:538-555). Button shown only while `events.eventRegEndDate >= now` (EL:538-544).
   On tap: `FFAppState().userChoosenEvent = eventUid`; if `eventType == 'Karting_IAME'` (EL:555-556) opens a modal
   bottom sheet `IameEventRegistrationWidget` (EL:577-585) with event id, championship id, banner, `evenLateFeeDate!`,
   colours and `PaymentQR!` (all force-unwrapped).
2. **Bottom sheet "Event Registration"** (ES). Loads `event_categories` where `event_id = event` ordered by
   `category_order` asc (ES:73-81) and the Firestore `racingControl_appSupport` single record (stream) for team names
   (ES:290-292). User picks **Entry Category** (ES:200-210) and **Team Name** (ES:320-327). Cancel → pop (ES:378-380).
3. **Register** (ES:420): duplicate check `event_registrations` where `driver_id = users.supaBaseUID`,
   `event_id`, `category` (ES:422-438). Found → alert "You have already Registered for this category in the selected
   event." (ES:439-458). Else confirm dialog "Proceed to Register for the Event !!" (ES:460-487); Cancel → pops the
   sheet (ES:558-560); Confirm → **insert** `event_registrations` (ES:489-500), alert "Registration form Created !!"
   (ES:501-520), then `context.goNamed('iameRegistration')` with eventID/driverID/category from the inserted row plus
   banner, lateFeeDate, colours, paymentQR (ES:522-557).
4. **Re-entry** from the "Registered Events" tab (EL:769-783 lists `event_registrations` where `driver_id =
   supaBaseUID` and `isEventCompleted = false`): status `approved` → label only (EL:1192-1208); `submitted` →
   "View Registration" pushes `iameRegistration` for `Karting_IAME` events (EL:1253-1310, 1400); `rejected` → label
   "Withdrew / Rejected" (EL:1444-1461); otherwise "Continue Registration", visible only while
   `eventRegEndDate >= now`, pushes `iameRegistration` (EL:1500-1560, 1652).
5. **Page `iameRegistration`** (route `/iameRegistration`, `requireAuth`, `allowedRoles {Driver}` —
   `lib/flutter_flow/nav/nav.dart:476-480`). On load (RW:66-117): sets banner, calls RPC
   `get_available_entry_numbers_string` → `psAvailableNumber` (RW:69-88), RPC `get_category_numbers` →
   `psallCategoryNumbers` (RW:89-107). Builds from `event_registrations` single row by driver_id/event_id/category
   (RW:194-209; re-queried on every rebuild). AppBar "Event Entry Form", back → events list (RW:249-256). Banner image
   (RW:303-355). Six-page `PageView`, swipe disabled (RW:366-371):
   - **P0 Basic Info** (RW:372-1885): event name/dates/location (RW:421-662); "Applicant Details" display from
     Firestore user (RW:685-1042); form `formKey2` (RW:1047): Competing Category + Entrant Team (display), FMSCI
     licence. Cancel → events list (RW:1594-1600). Status `pending_submission` → "Save & Next" validates + saves
     (RW:1749-1795); any other status → "Next" without saving (RW:1660-1684).
   - **P1 Competition number** (RW:1889-2745): lists every category's range (RW:1897-2093); form `formKey5`
     (RW:2150) with Option 1 / Option 2 dropdowns. Back / Next; pending → saves numbers (RW:2614-2665).
   - **P2 Address & Emergency** (RW:2745-5854): form `formKey4` (RW:2827); pending → saves to Firestore `users`,
     `app_users`, `event_registrations` (RW:5663-5786).
   - **P3 Entrant Details** (RW:5867-7146): form `formKey1` (RW:5936); pending → saves team fields (RW:7020-7067).
   - **P4 Declaration** (RW:7158-7557): one Yes/No radio; both branches only go Next (RW:7381-7477).
   - **P5 Payment** (RW:7568-10600): bank + UPI details, fee breakdown, payment form `formKey3` (RW:8941), upload,
     declaration checkbox. "Save" (pending only, RW:10027-10141) and status button: `submitted` → "Your Form is
     Submitted - Under Review" (no-op, RW:10220-10229); `approved` → "Registration Approved !!" (no-op,
     RW:10290-10299); else "Submit" (RW:10360-10533) → confirm "Submit the form for Event Entry . No Further
     Modification Allowed !!" → update → "Entry Registered !!" → `goNamed(UserEventsListPage)` (RW:10505-10507).
6. **`upload_document` component (UD)** is **not used anywhere** in `lib/` (no reference to `UploadDocumentWidget`
   outside its own folder). The IAME form uploads its payment proof inline on P5 instead.

## 2. Fields
| # | Section | Label (as shown) | Widget type | Source / prefill | Required? | Validation (exact rule + message) | Default | Saved to (table.column) | Notes |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Sheet | Entry Category | Dropdown (hint "Select Category...") | `event_categories.category_name` for event, by `category_order` (ES:73-81, 203-205) | No check | none; `formKey` never validated (ES:119-121) | null | `event_registrations.category` (insert, ES:495) | Null category: dup check drops the filter (`eqOrNull`, table.dart:103-105) and insert hits NOT NULL column (default 'NA' not applied to explicit null) |
| 2 | Sheet | Team Name | Dropdown (hint "Select Team...") | Firestore `racingControl_appSupport.iameKartingTeams` (ES:290-325) | No | none | null | `event_registrations.teamName` (ES:497) | One global team list for all IAME events; sheet shows empty box if the Firestore doc is missing (ES:310-312) |
| 3 | Sheet (hidden) | — | derived | Firestore `users.supaBaseUID` (`''` if null) | — | — | — | `event_registrations.driver_id` (ES:491-492) | also used for dup check |
| 4 | Sheet (hidden) | — | derived | `events.event_uid` | — | — | — | `event_registrations.event_id` (ES:493) | |
| 5 | Sheet (hidden) | — | derived | client `getCurrentTimestamp` | — | — | — | `event_registrations.registered_at` (ES:496) | DB trigger `event_registrations_stamp_times` overwrites with `now()` on INSERT |
| 6 | Sheet (hidden) | — | constant | — | — | — | `'pending_submission'` | `event_registrations.status` (ES:498) | |
| 7 | Sheet (hidden) | — | derived | `events.eventChampionship` | — | — | — | `event_registrations.championship_id` (ES:499) | drives the championship-wide number lock in RPC |
| 8 | P0 | Competing Category | Text (read-only) | `event_registrations.category` (RW:1174-1179) | — | — | '-' | — | |
| 9 | P0 | Entrant Team | Text (read-only) | `event_registrations.teamName` (RW:1253-1258) | — | — | '-' | — | Team can't be changed after the sheet |
| 10 | P0 | Applicant Details (name, DOB, ". Age - n", email, phone, blood group) | Text (read-only) | Firestore `currentUserDisplayName`, `dateOfBirth`, `cuurentAge`, auth email, `emergencyContact`, `bloodGroup` (RW:740-1042) | — | — | '-' | — | phone line shows Firestore `emergencyContact` |
| 11 | P0 | FMSCI License Number (hint "FMSCI License") | TextFormField | `event_registrations.fmsci_licenseNumber` (RW:1347-1352) | Yes | empty → "FMSCI License Number is required"; length < 3 → "Requires at least 3 characters." (RM:65-76) | row value | `event_registrations.fmsci_licenseNumber` (RW:1759-1777, `valueOrDefault(text,'-')`) | Upper-case formatter on web/desktop only (RW:1546-1561); section header "FMSCI/ASN RACING LICENSE NUMBER" |
| 12 | P1 | RACING NUMBER OPTION - 1 | Dropdown (hint "Select...") | options `psAvailableNumber` (RPC `get_available_entry_numbers_string`); value = `entry_number` (RW:2243-2259) | Yes (silent) | `no1DropDownValue == null` → returns with no message (RW:2624-2627) | row `entry_number` | `event_registrations.entry_number` = `int.tryParse(v) ?? 0` (RW:2632-2634) | Numbers taken by other drivers excluded; locked to driver's existing number in championship+category (see §3) |
| 13 | P1 | RACING NUMBER OPTION - 2 | Dropdown (hint "Select...") | options `psallCategoryNumbers` (RPC `get_category_numbers`, full range, nothing excluded); value = `entry_number_2` else '-' (RW:2364-2383) | No | none | `'-'` | `event_registrations.entry_number_2` = `(int.tryParse(v) ?? 0).toString()` (RW:2636-2640) | Unpicked → saved as `'0'`; may equal option 1 |
| 14 | P1 (hidden) | — | derived | option 1 value | — | — | — | Firestore `users.prefferedEntryNumber` (RW:2650-2656) | |
| 15 | P2 Address | Door No , Address Lane (header "Address Line 1") | TextFormField | Firestore `users.address.addressLane` (RW:121-122) | Yes | empty → "Door No , Address Lane is required" (RM:88-95) | prefill | Firestore `users.address.addressLane`; `app_users.address_lane_1` (RW:5679-5681, 5723-5725) | Title-case formatter web/desktop (RW:3157-3173) |
| 16 | P2 Address | Street Address | TextFormField | `users.address.streetLane` (RW:125-126) | Yes | empty → "Street Address is required" (RM:101-108) | prefill | `users.address.streetLane`; `app_users.address_lane_2` (RW:5682-5684, 5726-5728) | Title-case web/desktop |
| 17 | P2 Address | City | TextFormField | `users.address.city` (RW:129-130) | Yes | empty → "City is required" (RM:114-120) | prefill | `users.address.city`; `app_users.city`; `event_registrations.applicant_city` (RW:5685-5687, 5729-5731, 5764-5776) | Upper-case web/desktop |
| 18 | P2 Address | State/Region | TextFormField | `users.address.state` (RW:133-134) | Yes | empty → "State/Region is required" (RM:127-134) | prefill | `users.address.state`; `app_users.state` (RW:5688-5690, 5732-5734) | Upper-case web/desktop |
| 19 | P2 Address | Postal/Zip Code | TextFormField, number keyboard (RW:4072-4074) | `users.address.pincode` (RW:137-138) | Yes | empty → "Postal/Zip Code is required" (RM:141-148); no format/length check | prefill | `users.address.pincode`; `app_users.zipcode` (RW:5691-5693, 5735-5737) | |
| 20 | P2 Address | Country | Dropdown `INDIA` / `OTHERS` | `users.address.country`, else `'INDIA'` (RW:4089-4113) | No | none | stored country or INDIA | `users.address.country`; `app_users.country` — dropdown value unless `OTHERS` (RW:5694-5701, 5738-5745) | |
| 21 | P2 Address | Enter Country | TextFormField, shown only when Country = OTHERS (RW:4177-4214) | `users.address.country` (RW:141-142) | No | validator field never assigned (RM:156-157) → no check | prefill | replaces #20 in both writes when OTHERS | Upper-case web/desktop (RW:4356-4369) |
| 22 | P2 Emergency | Name | TextFormField | `users.eventEmegencyDetails.emergencyName` (RW:145-146) | Yes | empty → "Emergency Contact Person Name is required" (RM:163-170) | prefill | `users.eventEmegencyDetails.emergencyName`; `app_users.emergy_name` (RW:5706-5708, 5746-5748) | Upper-case web/desktop |
| 23 | P2 Emergency | Relationship - Father/Mother/Guardian | TextFormField | `eventEmegencyDetails.relationship` (RW:149-150) | Yes | empty → "Relationship - Father/Mother/Guardian is required" (RM:177-184) | prefill | `…relationship`; `app_users.emergy_relation` (RW:5711-5713, 5749-5751) | Upper-case web/desktop |
| 24 | P2 Emergency | Code (hint "+91") | TextFormField, maxLength 5 (RW:5076) | `emergencyPhone.split('-').first`, `'+91'` if empty (RW:153-159) | Yes | empty → "Code is required" (RM:190-196) | `+91` | part of `'<code>-<number>'` → `…emergencyPhone`; `app_users.emergy_contact` (RW:5709-5710, 5752-5753) | |
| 25 | P2 Emergency | Contact Number | TextFormField (default keyboard) | `emergencyPhone.split('-').last` (RW:162-165) | Yes | empty → "Emergency Contact Number is required" (RM:203-210); no digit/length check | prefill | as #24 | |
| 26 | P2 Emergency | Email ID | TextFormField | `eventEmegencyDetails.emergencyEmail` (RW:168-169) | Yes | empty → "Emergency Contact email ID is required"; `kTextValidatorEmailRegex` fail → "Enter vaild e-mail Address" (RM:217-227) | prefill | `…emergencyEmail`; `app_users.emergy_email` (RW:5714-5716, 5754-5756) | |
| 27 | P3 Entrant | Name Of Entrant / Team Manager | TextFormField | `event_registrations.teamManager` (RW:5958-5963) | Yes | empty → "Name Of Entrant / Team Manager is required" (RM:234-241) | row value | `event_registrations.teamManager` (RW:7033-7036) | Title-case web/desktop |
| 28 | P3 Entrant | Mobile Number Of Entrant / Team | TextFormField, `numberWithOptions(signed, decimal)` (RW:6380-6385) | `event_registrations.teamMangerPhone` (RW:6191-6196) | Yes | empty → "Mobile Number Of Entrant / Team  is required" (RM:247-254); no format check | row value | `event_registrations.teamMangerPhone` (RW:7040-7043) | |
| 29 | P3 Entrant | Email Address Of Entrant / Team | TextFormField | `event_registrations.team_email` (RW:6409-6415) | Yes | empty → "Email Address Of Entrant / Team is required"; regex fail → "Enter Valid e-mail ID" (RM:260-270) | row value | `event_registrations.team_email` (RW:7037-7039) | |
| 30 | P3 Entrant | 2026 FMSCI LICENCE Number Of Entrant / Team | TextFormField | `event_registrations.team_fmsciLicense` (RW:6622-6627) | Yes | empty → "2026 FMSCI LICENCE # of the Number Of Enterant / Team is required"; length < 3 → "Requires at least 3 characters." (RM:276-287) | row value | `event_registrations.team_fmsciLicense` (RW:7044-7047) | Upper-case web/desktop; "2026" hard-coded in label |
| 31 | P4 Declaration | Does Driver have any disability or is taking any prescribed drugs which should be notified to Circuit Medics? | Radio Yes / No | — | No | none | `'No'` (RW:7230-7235) | **not saved** | value never read |
| 32 | P5 Fees | Entry Fee - ₹ {entry_fee or late_entry_fee} | Radio, single option, pre-selected | `event_categories` row by event + `category_name` (RW:8342-8351, 8437-8447) | — | — | the one option | `event_registrations.tyre_amount` = the whole label string (RW:10068-10069, 10447-10448) | late fee when `now >= lateFeeDate` |
| 33 | P5 Fees | Tyre Fee - ₹ {tyre_fee} | Radio, single option | same row (RW:8523-8533) | — | — | the one option | **not saved** | |
| 34 | P5 Fees | Fuel Fee - ₹ {fuel_fee} | Radio, single option | same row (RW:8609-8619) | — | — | the one option | **not saved** | |
| 35 | P5 Fees | Total Payable: ₹ … | Text (computed) | entry/late + tyre + fuel, commas stripped, `double.tryParse ?? 0`, Indian grouping (RW:8758-8788) | — | — | — | **not saved** | force-unwraps row and all three fees (see §8) |
| 36 | P5 Payment | Payment Mode (hint "Select Payment Mode ...") | Dropdown `Bank Transfer` / `UPI Payment` | `event_registrations.tyrePaymentMode`, else `'-'` (RW:8983-9003) | Yes (Save + Submit) | not null/''/'-' → else snackbar "Choose Payment Amount, Mode and Transaction Date !!" (Save, RW:10035-10043, 10124) / "Choose Payment Mode , Transaction Date and accept the Declaration !!" (Submit, RW:10371-10379, 10515) | `'-'` | `tyre_paymentMode` **and** `payment_mode` (RW:10054, 10076; 10426, 10455) | |
| 37 | P5 Payment | Date of Transaction - For Payment | Date picker icon button + text | `_model.datePicked` else `psTyreTransDate` = row `tyre_PaymentTime` (set on P0 Next, RW:1671-1673) (RW:9135-9149, 9201-9290) | Yes (Save + Submit) | `psTyreTransDate != null || datePicked != null` (RW:10044-10049, 10380-10385); picker range 1900-01-01 … today | none | `tyre_PaymentTime` **and** `paid_at` (RW:10059-10067, 10083-10089; 10433-10440, 10461-10468) | cancelling the picker when a date is already set changes it to now (RW:9284-9290) |
| 38 | P5 Payment | Payment UTR Reference (hint "Transcation Reference Number"; header "UTR Number - For Payment ") | TextFormField | `event_registrations.typrePaymentUTR` (RW:9345-9350) | Submit only | empty → "UTR Reference is required"; length < 3 → "Requires at least 3 characters." (RM:306-317); checked by `formKey3.validate()` on Submit only (RW:10363-10369) | row value | `typre_paymentUTR` **and** `payment_reference` (RW:10056-10058, 10078-10080; 10429-10432, 10457-10460) | Upper-case web/desktop; Save stores blank UTR |
| 39 | P5 Payment | Upload the Transcation → "Select" | Button, gallery image picker | existing `attachmentLink` shown as image (RW:9553-9616); new upload preview (RW:9801-9829) | No | `validateFileFormat`: png/jpeg/gif/mp4 by extension, else snackbar "Invalid file format: …" (upload_data.dart:15, 235-245) | — | `event_registrations.attachmentLink` = new URL else existing (RW:10070-10075, 10449-10454) | button hidden only when status = `submitted` (RW:9619-9621); see §5 |
| 40 | P5 | I have read and agree to the Declaration | Checkbox + link to `https://www.iameseries.in/pdf/Driver-Declaration-IAME.pdf` | — | Yes (Submit) | must be `true` (RW:10387-10388) | **`true`** (RW:9866-9867) | **not saved** | pre-ticked |
| 41 | P5 (hidden) | — | constant | — | — | — | `'29200'` | `event_registrations.payment_amount` (RW:10081-10082, 10469-10470) | same for every category/date |
| 42 | P5 Submit (hidden) | — | constant | — | — | — | `'submitted'` | `event_registrations.status` (RW:10441-10442) | |
| 43 | P5 Submit (hidden) | — | client now | — | — | — | — | `event_registrations.registered_at` (RW:10443-10446) | overwrites the creation time (trigger only stamps on INSERT) |

Field count: 43 rows (30 user inputs incl. display-only rows 8-10 and computed #35; 13 hidden/derived/constant).
Not written by this form: `entry_number_3`, `isRookie`, vehicle/tyre fields, `issuingASN`, `somOK`, approval columns.

## 3. Category-dependent behaviour
- **Category list** = the event's `event_categories` rows by `category_order` (ES:73-81). Prod 2026-11-27: Round 5
  IAME Series India → IAME X30 MINI U10 (1), IAME X30 MINI (2), IAME X30 JUNIOR (3), IAME X30 SENIOR (4); Winter Cup
  Round 1 → Mini U10, Mini, Junior, Senior.
- **Number range** `start_number_min/max` per event category. Prod: Mini U10 1-99, Mini 1-99, Junior 101-199,
  Senior 201-299 (both championships). P1 lists the ranges of **all** categories as text (RW:2016-2041).
  - Option 1 (RPC `get_available_entry_numbers_string(p_event_id, p_category_name, p_driver_id)`, text[]): if the
    driver already has a non-null `entry_number` in the same **championship + category** with status
    pending/submitted/approved → only that number. Else range minus numbers held by **other** drivers in the same
    category, in this event **or** anywhere in the championship. Empty if range not configured.
  - Option 2 (RPC `get_category_numbers(p_category_name, p_event_id)`, SECURITY DEFINER): whole range, nothing removed.
  - Mini U10 and Mini share 1-99 but the RPC only blocks within the same category name, so both can hold the same number.
- **Fees** from the event-category row (text columns): `entry_fee` before `events.evenLateFeeDate`, `late_entry_fee`
  from that date on (RW:8439, 8778-8784), plus `tyre_fee`, `fuel_fee`. Prod: Winter Cup 17,700 / late 26,550 /
  tyre 7,500 / fuel 4,000 (all four categories); Round 5 entry "Rs.23,600/-", late "0", tyre "Rs.23,600/-", fuel NULL.
- **Not used by the IAME form** although configured on `event_categories`: `min_age`/`max_age`,
  `min_weight`/`max_weight` (Winter Cup has min_age 8-10 for Mini U10 and min_weight 108/110/145/158),
  `noTeamName`, `lot_CompNumber`, `hasRookieCategory`, `category_type`, `championship_category_id`.
- No category-specific text, validation or document requirement in the form.

## 4. Supabase reads & writes
| Step | Operation | Table / RPC / API call | Columns / params | file:line |
|---|---|---|---|---|
| Events list | select | `event_registrations` (Registered tab) | `driver_id = supaBaseUID`, `isEventCompleted = false` | EL:769-783 |
| Events list re-entry | select | `events` | `event_uid = registration.event_id` → `eventType` | EL:1262-1275, 1520-1529 |
| Sheet | select | `event_categories` | `event_id`, order `category_order` asc | ES:73-81 |
| Sheet | stream (Firestore) | `racingControl_appSupport` (single) | `iameKartingTeams` | ES:290-325 |
| Sheet Register | select | `event_registrations` | `driver_id`, `event_id`, `category` | ES:422-438 |
| Sheet Confirm | **insert** | `event_registrations` | driver_id, event_id, category, registered_at, teamName, status, championship_id | ES:489-500 |
| Page load | RPC POST | `get_available_entry_numbers_string` (`getUniqueEntryNumberCall`) | p_event_id, p_driver_id, p_category_name | RW:69-88; `lib/backend/api_requests/api_calls.dart:316-352` |
| Page load | RPC POST | `get_category_numbers` (`getcategorynumbersCall`) | p_event_id, p_category_name → `$.*.generated_number` | RW:89-107; api_calls.dart:280-314 |
| Build (every rebuild) | select single | `event_registrations` | driver_id, event_id, category | RW:194-209 |
| Build | select single ×2 | `events` | `event_uid` (name, dates, location) | RW:303-309, 421-428 |
| P0 build | get (Firestore) | `racingControl_appSupport` (single) | loaded, value unused | RW:1057-1091 |
| P0 Save & Next | **update** | `event_registrations` where `id` | `fmsci_licenseNumber` | RW:1759-1777 |
| P1 Next | **update** | `event_registrations` where `id` | `entry_number` (int), `entry_number_2` (text) | RW:2629-2648 |
| P1 Next | update (Firestore) | `users/{uid}` | `prefferedEntryNumber` | RW:2650-2656 |
| P2 Next | update (Firestore) | `users/{uid}` | `address{addressLane, streetLane, city, state, pincode, country}`, `eventEmegencyDetails{emergencyName, emergencyPhone, relationship, emergencyEmail}` (`clearUnsetFields: false`) | RW:5674-5719 |
| P2 Next | **update** | `app_users` where `id = driverID` | address_lane_1, address_lane_2, city, state, zipcode, country, emergy_name, emergy_relation, emergy_contact, emergy_email | RW:5720-5763 |
| P2 Next | **update** | `event_registrations` where `id` | `applicant_city` | RW:5764-5777 |
| P3 Next | **update** | `event_registrations` where `id` | teamManager, team_email, teamMangerPhone, team_fmsciLicense | RW:7030-7056 |
| P5 build | select single | `event_categories` | `event_id`, `category_name` → entry/late/tyre/fuel fee | RW:8340-8381 |
| P5 Save | **update** | `event_registrations` where `id` | tyre_paymentMode, typre_paymentUTR, tyre_PaymentTime, tyre_amount, attachmentLink, payment_mode, payment_reference, payment_amount, paid_at | RW:10051-10097 |
| P5 Submit | **update** | `event_registrations` where `id` | same as Save + `status='submitted'`, `registered_at=now` | RW:10423-10479 |
| DB side | triggers | `event_registrations` | `event_registrations_stamp_times` (INSERT: registered_at := now()); `trg_entry_number_sync` (AFTER UPDATE OF entry_number → race_results); `trg_seed_race_results_on_approval` (AFTER UPDATE OF status) | catalog query `pg_trigger` 2026-11-27 |

DB constraints relevant: `status` CHECK in (pending_submission, submitted, approved, rejected); `category` text NOT NULL
default 'NA'; `entry_number` integer; `entry_number_2` text; no unique constraint on (event, driver, category) or on
entry number — uniqueness is only the client duplicate check and the RPC.

## 5. Storage uploads
- **IAME form (P5, RW:9664-9747)**: `selectMedia(storageFolderPath: 'iame_bucket/entry_documents', imageQuality: 53,
  mediaSource: photoGallery, multiImage: false)` → one image; `validateFileFormat` allows `image/png`, `image/jpeg`,
  `image/gif`, `video/mp4` by file extension (upload_data.dart:15, 235-245). Uploaded at once with
  `uploadSupabaseStorageFiles(bucketName: 'iame_bucket')` (`lib/backend/supabase/storage/storage.dart:4-28`,
  `uploadBinary`, `contentType: null`, returns public URL).
- **Path**: `_getStoragePath` → `'iame_bucket/entry_documents/<microsecondsSinceEpoch>.<ext>'`
  (upload_data.dart:337-350) **inside** bucket `iame_bucket` — so the object key repeats the bucket name:
  `.../object/public/iame_bucket/iame_bucket/entry_documents/<ts>.<ext>`. Bucket `iame_bucket` is public
  (`storage.buckets`, 2026-11-27).
- URL reaches the DB only on Save/Submit (`attachmentLink`); an upload without Save leaves an orphan file.
- **Preview**: P5 shows `Image.network(getCORSProxyUrl(attachmentLink))` (RW:9603-9616) and the fresh upload
  (RW:9815-9829) — image only, no PDF handling. `isUrlPDF` is **not** used by the live IAME flow; it is used only in
  the unused `upload_document` component (UD:746, 784), where `isUrlPDF(null)` throws and any URL containing ".pdf"
  counts as PDF (bug B1b, `lib/flutter_flow/custom_functions.dart:130-132`).
- **`upload_document` component (unused)**: `selectFiles(multiFile: true)` any type (UD:96-98), uploads to the same
  bucket/folder (UD:348-358, 646-656) and keeps URLs in component state only (UD:390-393, 688-691) — nothing written
  to the DB; after picking files it calls `updateUploadedImageFilesAtIndex(length, …)` on an empty list (UD:141-147).

## 6. Outputs
- **Entry list** `of_entry_list_page`: `event_registrations` where `somOK = true` (organiser flag), event, category;
  shows `entry_number`, `teamName`, `app_users.name` (`lib/pages/user_pages/function_pages/entry_list/of_entry_list_page/of_entry_list_page_widget.dart:62-76, 555-563`).
- **Scrutineer driver list** `with_a_drop_page`: filters `somOK`, `teamName`, `isScrutineerOK`, `category`, ordered by
  `entry_number` (`lib/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/with_a_drop_page_widget.dart:66-92, 242, 794`).
- **Kart driver scrutiny / kart vehicle scrutiny** read the registration row; show `entryNumber`
  (`kart_driver_scrutinycheck_widget.dart:198, 527`; `kart_scrutinycheck_widget.dart:185, 261`) and `teamName`
  (`kart_scrutinycheck_widget.dart:502`).
- **Scrutiny sheet PDF / Excel**: `entry_number`, `category` from `event_registrations`; `name`, `bloodGroup` from
  `app_users` (`lib/custom_code/actions/generate_scrutiny_sheet_pdf.dart:48-63, 145-148, 186, 213, 217`;
  `generate_scrutiny_sheet_excel.dart:56, 133-134`).
- **Weighment sheet**: `driver_id, category, entry_number` (`lib/custom_code/actions/generate_weighment_sheet.dart:92-93, 117, 148, 280`).
- **Race results** via DB triggers on `entry_number` / `status` (§4).
- `previewButton` (registration preview sheet) is used by JK only; IAME has no preview.
- Payment, address, emergency and entrant fields are not read by any output traced in this repo (organiser web app
  may read them — not visible here).

## 7. Shared-section candidates
- **Category + team picker with duplicate check and pending insert** (#1-7) — same pattern as MECO/JK sheets.
- **FMSCI licence** (#11).
- **Competition number preference** (#12-14) with the two RPCs.
- **Address block** (#15-21) and **emergency contact block** (#22-26) — prefilled from Firestore user, written to
  Firestore `users` + `app_users`; strong candidate for one shared section.
- **Entrant / team manager block** (#27-30).
- **Medical declaration** (#31) + **declaration checkbox/link** (#40).
- **Payment block** (#32-39, 41): bank/UPI details, fee breakdown, mode, date, UTR, proof upload.
- **Submit / status gating** (#42-43; per-page `pending_submission` save-vs-next pattern; submitted/approved labels).
- Read-only **applicant summary** (#10) and **event header** (name, dates, location, banner).
Observation only.

## 8. Quirks & suspected bugs
1. **`payment_amount` hard-coded `'29200'`** for every category and date (RW:10082, 10470). It equals the Winter Cup
   early total (17,700 + 7,500 + 4,000); late total shown would be 38,050; Round 5 values differ completely.
2. **Total Payable force-unwraps the fees** (`containerEventCategoriesRow!`, `.entryFee!`/`.lateEntryFee!`,
   `.tyreFee!`, `.fuelFee!`, RW:8781-8788). Round 5 (IAME Series India) has `fuel_fee` NULL → null-check error on the
   payment page for that event; non-numeric fees like "Rs.23,600/-" parse to 0.
3. **`tyre_amount` stores the Entry Fee label** ("Entry Fee - ₹ 17,700"), not the tyre fee (RW:10068-10069,
   10447-10448); payment mode/UTR/date are each written to two column pairs (`tyre_*` and `payment_*`/`paid_at`).
4. **Bank / UPI details and QR are hard-coded** (RA Motorsports HDFC account, UPI ID, asset `assets/images/IAME_qr.jpeg`,
   RW:7663-8295); the event's `PaymentQR` is passed in (`paymentQR`, RW:36, 46) but never shown.
5. **Declaration checkbox defaults to ticked** (RW:9866-9867) and the medical Yes/No answer (#31) is never saved.
6. Option 2 number: unpicked saves `'0'`; options include numbers taken by others; may equal option 1 (RW:2636-2640).
7. Option 1 empty → "Next" silently does nothing (RW:2624-2627); if the RPC call fails the `as List?)!` cast throws.
8. Bottom sheet has no required check on category: null category → duplicate check ignores category (any existing
   registration for the event blocks) and the insert sends NULL into NOT NULL `category`.
9. Non-pending statuses (`submitted`, `approved`, `rejected`) make pages 0-3 "Next" without saving while fields stay
   editable; for `rejected`, P5 still shows **Submit**, which re-sets status to `submitted` (RW:10360-10533).
10. Upload button stays visible for `approved`/`rejected`; uploads happen before Save, so unsaved uploads orphan
    files. Storage key repeats the bucket name (`iame_bucket/iame_bucket/entry_documents/...`).
11. Save validates only mode + date; UTR can be saved blank (RW:10035-10050). Submit overwrites `registered_at`.
12. Placeholder image `https://picsum.photos/seed/103/600` rendered under the form on every page (RW:~10618-10622).
13. P0 card is wrapped in an unused Firestore `racingControl_appSupport` fetch; if that doc is missing the FMSCI field
    disappears (RW:1057-1091).
14. `currentUserDocument!` force-unwrapped in `initState` for emergency phone split (RW:157, 165); a phone without
    '-' fills both Code and Contact Number with the whole value.
15. Date picker: cancelling when a date was already picked replaces it with now (RW:9284-9290).
16. Upper/title-case formatters apply on web/desktop only (`!isAndroid && !isiOS`), so stored case differs by platform.
17. `upload_document` component is dead code with its own bugs (UD:141-147 RangeError; B1b `isUrlPDF`).
18. Unused model state: `psCategory`, `psFeeTransDate`, `apiResulto4e8` kept only for parsing; `formKey5` has no
    validators. On page load it sets the three fee radios to `"true"` if their controllers already exist (RW:108-116)
    — normally a no-op because page 5 is not built yet.

## 10. Changes after step 1 (verified 2026-11-28, uncommitted; line numbers = RW current)
Sections 1-8 describe the code at 0b4ee9a (pre-change); where they differ, THIS section wins.
- #1/Sheet: Register needs a category (ES:423-427, message), before the duplicate check. Quirk 8 fixed.
- #11 FMSCI, #15-23, #27, #30, #38: `normalizeTextCase()` (model:~30-55) runs at save on every platform: CAPS for FMSCI,
  city, state, country(OTHERS), emergency name, relationship, entrant FMSCI, UTR; Title for address 1/2, entrant manager.
  Called in P0 save (RW:1746), P2 save (RW:5667), P3 save (RW:7029), P5 Save (RW:10035) and Submit (RW:10369), pending only.
- #12 P1: Option 1 not chosen -> message (RW:2625); RPC result casts default to [] (RW:77-85, 97-105).
- #24/#25 phone prefill: `splitStoredPhone` at first '-'; none -> '+91' + whole value (RW:157-163); null-safe.
- #31 medical: radio default = saved `medical_disclosure` else 'No' (RW:7245); P4 pending Next writes
  `event_registrations.medical_disclosure` (RW:7482-7494). Column exists (text, nullable). 8 live rows all NULL.
- #35/#41 `payment_amount` = Total Payable string (no commas, e.g. '29200') on Save (RW:10083) and Submit (RW:10480);
  omitted if fee row not loaded (`_model.feeRow`, set when the P5 fee FutureBuilder resolves). Null fees count 0, no crash.
  Rule: `now < events.evenLateFeeDate` (date, local midnight) -> entry_fee else late_entry_fee, + tyre + fuel.
  Winter Cup (all 4 categories): until 19 Dec = 17,700+7,500+4,000 = **29,200**; from 20 Dec = 26,550+11,500 = **38,050**.
  Round 5 (closed) would give 0+... text fees "Rs.23,600/-" parse to 0.
- #37 date picker cancel keeps the chosen date.
- #43 Submit `registered_at` = `now.toUtc().toIso8601String()` (RW:~10454). Column timestamptz NOT NULL; trigger
  `event_registrations_stamp_times` (BEFORE INSERT OR UPDATE) only stamps registered_at on INSERT, so the value sticks.
  Other timestamps (`tyre_PaymentTime`, `paid_at`) still local-midnight without offset (unchanged).
- P5 status button: submitted -> label, approved -> label, pending_submission -> Submit, else (rejected) -> red
  StatusChip "This entry was rejected and can't be submitted again." (RW:10611-10618). Quirk 9 (rejected re-submit) fixed.
- P0 FMSCI card no longer hidden when the Firestore `racingControl_appSupport` doc is missing (fetch kept, unused).
- Picsum placeholder removed. Quirks fixed by step 1: 1 (amount), 2 (fuel NULL crash), 5 (medical not saved), 7, 8, 9,
  12, 13, 14, 15, and 16 (case now identical on all platforms).
- Unchanged: all other columns/values per page, RPCs, storage upload, number lock, Firestore writes.

## 9. Open questions for the user
1. Should `payment_amount` be the shown total (per category, early/late) instead of fixed 29,200? Is 29,200 Winter
   Cup–specific?
2. Should the payment page show the event's own `PaymentQR` / bank details instead of the hard-coded RA Motorsports
   ones (same account for IAME Series and Winter Cup?).
3. Is `tyre_amount` = "Entry Fee - ₹ …" label intended, and do the organiser app/reports read `tyre_*` or `payment_*`?
4. Should the medical-disclosure answer be stored? Should the declaration checkbox start unticked?
5. Should age (`min_age`/`max_age`) or weight limits configured for Winter Cup be enforced in the form? (Currently not.)
6. Should a `rejected` entry be able to re-submit from the app?
7. Is the `upload_document` component still wanted, or can it be removed with the dead-code cleanup?
8. Team list comes from one Firestore list for all IAME events — correct for both championships?
9. Round 5 (IAME Series India) has `fuel_fee` NULL — is that event still viewable/editable by drivers, or closed?
