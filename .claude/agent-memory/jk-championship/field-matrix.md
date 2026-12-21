# JK entry form — field matrix

> **Changed 2026-12-22 (line numbers below for the events list and the Register sheet are the OLD code):** cards are in
> `user_events_list_page/event_cards.dart`, button actions and form parameters in `user_pages/event_actions.dart`.
> Register / Continue Registration show only from `eventRegStartDate` to `eventRegEndDate` (IST, both days included;
> `eventRegistrationOpen`). The sheet is drawn by `lib/components/register_sheet.dart`; its Register handler is
> `_register()`, unchanged: same fields, checks and insert.

Status: draft for user sign-off · built 2026-11-27 from code at 0b4ee9a · championships covered: JK Tyre FMSCI
Indian National Car Racing Championship (`CTRJKT`, 4 events) and JK Tyre Racing Festival (`JKTRF`, 1 event).
RPPL / Indian Racing Festival is out of scope (on hold).

Abbreviations: `EL` = `lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart`,
`C` = `lib/pages/user_pages/jk_pages/j_k_registration_component/j_k_registration_component_widget.dart`,
`W` = `lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_widget.dart`,
`M` = `lib/pages/user_pages/jk_pages/j_k_registration/j_k_registration_model.dart`,
`PB` = `lib/custom_code/actions/preview_button.dart`. `reg` = the `event_registrations` row loaded by `W:277-315`.
`ctype` = `_model.queriedCategory.firstOrNull.categoryType`, i.e. **`event_categories.category_type`** (not
`championship_categories.category_type`). "pending" = `reg.status == 'pending_submission'`.

## 1. Flow
1. **Events list → Upcoming tab.** "Register for Event" button only when `eventRegEndDate >= now` (`EL:537-546`).
   Tap sets `FFAppState().userChoosenEvent` (`EL:548-551`); `eventType == 'Racing'` opens bottom sheet
   `JKRegistrationComponentWidget(pEventUD, pChmpshipID, pBanner, pLateFeeDate, eventpColour, eventpText)` (`EL:637-670`).
2. **Category sheet** (`C`). Loads `event_categories` where `event_id = pEventUD`, order `category_order` asc (`C:74-82`).
   User picks "Entry Category" (dropdown of `category_name`, `C:203-210`). "Cancel" pops (`C:259-260`).
   "Register" (`C:302-442`): query `event_registrations` by `driver_id = currentUser.supaBaseUID`, `event_id`, `category`
   (`C:304-319`). Row exists → dialog "Check Registered Events Tab !" (`C:320-337`). Else confirm "Event Registration." /
   "Proceed to Register for the Event !" (`C:339-366`); Confirm → INSERT (`C:370-379`) → dialog "Registration form created !"
   (`C:380-399`) → `context.goNamed('JKRegistration', eventID, driverID, category, banner, eventpColour, eventpText,
   enableNote=false, isReadOnly=false)` (`C:401-438`); Cancel → pop sheet (`C:440`).
3. **Re-entry from Registered Events tab:** status `submitted` → "View Registration" pushes JK form with `isReadOnly=true`
   (`EL:1254-1345`); `approved` → "Registration Approved ! Check Race Tab !!" (no navigation, `EL:1193-1210`);
   `rejected` → "Withdrew / Rejected" (`EL:1445-1461`); otherwise (pending) "Continue Registration" (only while
   `eventRegEndDate >= now`) pushes JK form with `isReadOnly=false` (`EL:1504-1652`).
   Route `JKRegistration` = `/jKRegistration`, `requireAuth: true`, `allowedRoles: {Driver}` (`lib/flutter_flow/nav/nav.dart:516-521`).
4. **JK form page load** (`W:74-135`): `event_categories` by `event_id` + `category_name` → `queriedCategory`
   (`W:77-87`); `psIsRookieCategory = hasRookieCategory ?? false` (`W:88-91`); RPC `get_available_entry_numbers_string`
   → `psAvailableNumber` (`W:94-113`); RPC `get_category_numbers` → `psallCategoryNumbers` and, inside the same success
   branch, `psIdProofUrl = Firestore users.user_id_proof` (`W:114-134`). Controllers prefilled from the Firestore user doc
   (`W:143-253`). Body: `event_registrations` single row (driver/event/category) (`W:276-315`); header banner loads `events`
   by `event_uid` (`W:382-388`). App bar back → `UserEventsList` (`W:336-338`).
5. **PageView, 5 pages, swipe disabled** (`W:444-448`):
   - **P0 "Register for the event - Basic Info"** (`W:465`): event card (`events` by `event_uid`, `W:491-497`), applicant
     details (read-only), Competing Category, Rookie, [touring] Vehicle Make/Model + Tyre Size, ASN + licence.
     Buttons: Cancel → events list (`W:2485-2490`); if not pending → "Next" (sets `psPdfUrl`, `psCategoryTeamid`, next page,
     `W:2545-2571`); if pending → "Save & Next" (validate `formKey4`, touring check, licence check, UPDATE, next page,
     `W:2637-2795`).
   - **P1 "Choose Competition Number"** (`W:2881-3974`): `event_categories` single row by event + category name
     (`W:2882-2892`); range text; if `lot_CompNumber == false` → 3 number dropdowns (`W:3122-3567`), else "Choice of Number
     will be allocated via Lot." (`W:3568-3634`). Back → previous (`W:3646-3654`). Next: not pending → next page
     (`W:3717-3733`); pending → UPDATE numbers (`W:3806-3889`).
   - **P2 "Please provide your address and emergency contact details"** (`W:3976-11488`): Permanent Address, ID Proof,
     Emergency Contact, Emergency Address Details, Driver Profile. Back → previous (`W:10963-10971`). Next: not pending →
     onemake → `animateToPage(4)` else next (`W:11027-11066`); pending → ID-proof check, validate `formKey3`, Firestore +
     `app_users` + `event_registrations` UPDATE, then same onemake jump (`W:11130-11413`).
   - **P3 "Entrant Team Details"** (`W:11489-13140`): teams from `championship_teams`. Back → previous (`W:12798-12808`).
     Next: not pending → next (`W:12880-12900`); pending → validate `formKey1`, team-null dialog, UPDATE (`W:12974-13048`).
   - **P4 Insurance + submit** (`W:13141-14040`): "High Risk Insurance (Min 10 Lakhs)" PDF, FMSCI circular link
     (`W:13413-13418`). Back: onemake → `animateToPage(2)` else previous (`W:13451-13481`). Preview (`W:13542-13549`),
     Save (pending only, `W:13601-13646`), Submit / status labels (`W:13718-14019`). Submit → confirm → UPDATE → dialog
     "Successful !" → `goNamed(UserEventsList)` (`W:13851-13937`).

## 2. Fields
"Req" = blocks progress. Validators not assigned in `M.initState` (`M:460-493`) are null = no validation.
Label/hint text exact as in code (typos kept).

| # | Section | Label (as shown) | Widget type | Source / prefill | Required? | Validation (exact rule + message) | Default | Saved to (table.column) | Shown for category_type | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Sheet | Entry Category (hint "Select Category...") | Dropdown | `event_categories.category_name` for event, by `category_order` (`C:74-82,203-210`) | No check | none — `formKey` never validated (`C:121-122`) | null | `event_registrations.category` (INSERT `C:374`) | all | Null category → `eqOrNull` drops filter (`lib/backend/supabase/database/table.dart:103-105`); see Q§8 |
| 2 | Sheet (hidden) | — | derived | `currentUserDocument.supaBaseUID` | — | — | '' | `event_registrations.driver_id` (`C:372-373`) | all | Also passed as route `driverID` |
| 3 | Sheet (hidden) | — | derived | `pEventUD` | — | — | — | `event_registrations.event_id` (`C:374`) | all | |
| 4 | Sheet (hidden) | — | derived | client `getCurrentTimestamp` | — | — | — | `event_registrations.registered_at` (`C:376-377`) | all | DB trigger `event_registrations_stamp_times` overwrites with `now()` on INSERT |
| 5 | Sheet (hidden) | — | constant | `'pending_submission'` | — | — | — | `event_registrations.status` (`C:378`) | all | |
| 6 | Sheet (hidden) | — | derived | `pChmpshipID` (= `events.event_championship`) | — | — | — | `event_registrations.championship_id` (`C:379`) | all | |
| 7 | P0 Applicant Details | name, email, phone, blood group, DOB, ". Age - n" | Text (read-only) | Firestore `currentUserDisplayName`, `currentUserEmail`, `users.emergencyContact`, `bloodGroup`, `dateOfBirth`, `cuurentAge` (`W:797-1050`) | — | — | '-' | not saved | all | Phone row shows Firestore `emergencyContact` |
| 8 | P0 Competing Category | (value) | Text (read-only) | `reg.category` (`W:1137-1188`) | — | — | '-' | not saved | all | |
| 9 | P0 | Rookie / "Participating as a Rookie " | CheckboxListTile | `reg.isRookie!` (`W:1246-1249`) | No | none | `reg.isRookie` | `event_registrations.isRookie` = `rookiecheckboxValue ?? false` (`W:2744-2750`) | any category with `event_categories.hasRookieCategory == true` (`W:1222-1226`) | Disabled when `isReadOnly`. When hidden, Save & Next writes `false` |
| 10 | P0 Vehicle Make/Model | Make/Model (hint "Enter Vehicle Model") | TextFormField, words caps | `reg.vehicleModel` (`W:1434-1438`) | Yes for touring (snackbar) | no field validator; on Save & Next: `ctype=='touring' && (text=='' \|\| text=='NA' \|\| tyre==null/''/'NA')` → snackbar " Vehicle Make / Tyre Size Missing !!" (`W:2647-2692`) | '' | `event_registrations.vehicleModel` (`W:2734-2736`) | `touring` only (`W:1359-1366`) | Written for every type (empty text when hidden) |
| 11 | P0 Vehicle Tyre Size | (hint "Select...") | Dropdown `15" Tyres` / `17" Tyres` | `reg.tyreSize` (`W:1682-1693`) | Yes for touring (same check as #10) | see #10 | DB default `'NA'` | `event_registrations.tyre_size` (`W:2751-2752`) | `touring` only | onChanged shows dialog "Tyre Size" / "<value> is selected." (`W:1699-1722`). Not disabled when `isReadOnly` |
| 12 | P0 | "2W COMPETITION LICENSE ISSUING ASN" / "4W COMPETITION LICENSE ISSUING ASN" (hint "Choose ASN...") | Dropdown `FMSCI` / `OTHERS` | from `reg.issuingASN`: null/''/'FMSCI' → `FMSCI`, else `OTHERS` (`W:1839-1861`) | — | none | `FMSCI` | `event_registrations.issuing_ASN` = `'FMSCI'` if FMSCI, else #13 text (`W:2737-2743`) | all; label "2W" only for `onemake_2w`, otherwise "4W" incl. null (`W:1800-1808`) | onChanged sets #13 text to 'FMSCI' or '' (`W:1862-1875`) |
| 13 | P0 | ASN name (hint "ASN License Number") | TextFormField, CAPS | `reg.issuingASN` (`W:1954-1959`) | Yes when visible | `formKey4`: empty → "Issuing ASN is required"; length<3 → "Requires at least 3 characters." (`M:101-112`) | '' | `event_registrations.issuing_ASN` | all, when #12 == `OTHERS` (`W:1938-1942`) | |
| 14 | P0 | "<ASN> LICENSE NUMBER" header; field "License Number" (hint "ASN License") | TextFormField, CAPS | `reg.fmsciLicenseNumber` (`W:2240-2244`) | Yes except `onemake_2w` | no field validator; Save & Next: `ctype != 'onemake_2w' && text==''` → snackbar "FMSCI License Number is Missing!!" (`W:2694-2725`) | '' | `event_registrations.fmsci_licenseNumber` (`W:2730-2733`) | all (shown for 2W too, optional there) | Header uses #13 text, default 'FMSCI' (`W:2193-2199`). `enabled: !isReadOnly` |
| 15 | P1 | "RACING NUMBER OPTION - 1" (hint "Select...") | Dropdown | options `psAvailableNumber` (RPC `get_available_entry_numbers_string`); value `reg.entryNumber` (`W:3237-3252`) | Yes (silent) | if null → `return` with no message (`W:3843-3847`) | `reg.entry_number` | `event_registrations.entry_number` = `int.tryParse(v) ?? 0` (`W:3851-3854`); Firestore `users.preffered_entry_number` (`W:3872-3878`) | all where `event_categories.lot_CompNumber == false` (`W:3122-3127`) | RPC returns only the driver's already-held number if one exists in this championship+category |
| 16 | P1 | "RACING NUMBER OPTION - 2" | Dropdown | options `psallCategoryNumbers` (RPC `get_category_numbers`, full range); value `reg.entryNumber2 ?? '-'` (`W:3355-3373`) | No | none | '-' | `event_registrations.entry_number_2` = `(int.tryParse(v) ?? 0).toString()` → `'0'` when '-' (`W:3855-3859`) | same as #15 | Options include numbers already taken |
| 17 | P1 | "RACING NUMBER OPTION - 3" | Dropdown | same as #16; value `reg.entryNumber3 ?? '-'` (`W:3469-3488`) | No | none | '-' | `event_registrations.entry_number_3` = raw value (writes `'-'`) (`W:3860-3861`) | same as #15 | No uniqueness check between options 1/2/3 |
| 18 | P1 (hidden) | "Choice of Number will be allocated via Lot." | derived | — | — | — | — | `event_registrations.entry_number = 0` (`int.tryParse('00')`) (`W:3807-3825`) | categories with `lot_CompNumber == true` | Only when `== true`; `null` → see §8 |
| 19 | P2 Permanent Address / Address Details | Door No , Address Lane | TextFormField | Firestore `users.Address.Address_Lane` (`W:143-144`) | Yes | "Door No , Address Lane is required" (`M:131-138`) | — | Firestore `users.Address.Address_Lane`; `app_users.address_lane_1` (`W:11223-11225, 11293-11295`) | all | |
| 20 | P2 | Street Address | TextFormField | `Address.Street_Lane` (`W:147-148`) | Yes | "Street Address is required" (`M:144-151`) | — | Firestore `Address.Street_Lane`; `app_users.address_lane_2` | all | |
| 21 | P2 | City | TextFormField | `Address.city` (`W:151-152`) | Yes | "City is required" (`M:157-163`) | — | Firestore `Address.city`; `app_users.city`; **`event_registrations.applicant_city`** (`W:11346-11348`) | all | |
| 22 | P2 | State/Region | TextFormField | `Address.State` (`W:155-156`) | Yes | "State/Region is required" (`M:169-175`) | — | Firestore `Address.State`; `app_users.state` | all | |
| 23 | P2 | Postal/Zip Code | TextFormField, number kb, maxLength 6 (`W:5321-5331`) | `Address.pincode` (`W:159-160`) | Yes | "Postal/Zip Code is required" (`M:182-189`) | — | Firestore `Address.pincode`; `app_users.zipcode` | all | No digit/length-min check |
| 24 | P2 | (country, hint "Select...") | Dropdown `INDIA` / `OTHERS` | `Address.country ?? 'INDIA'` (`W:5351-5371`) | — | none | `INDIA` | Firestore `Address.country`, `app_users.country` = #25 text if `OTHERS`, else dropdown value (`W:11238-11245, 11308-11315`) | all | Prefill can be a value not in the options (e.g. stored custom country) |
| 25 | P2 | " Country" | TextFormField, CAPS | `Address.country` (`W:163-164, 5458-5475`) | No | none (`countryTextFieldTextController1Validator` null) | — | see #24 | all, when #24 != `INDIA` (`W:5439-5443`) | |
| 26 | P2 ID Proof | "Upload a clear photo of a valid government ID (Aadhaar, Passport or Driving Licence)." / button "Upload ID Proof (Only Image)" | Image picker (camera/gallery sheet), `imageQuality: 70` | `users.user_id_proof` (Firestore) shown as image if non-empty (`W:131-132, 5749-5765`) | Yes | P2 Next (pending): `psIdProofUrl` null/'' → snackbar "Upload ID Proof" (`W:11132-11134, 11389-11408`); file must be png/jpeg/gif/mp4 MIME else "Invalid file format: <mime>" (`lib/flutter_flow/upload_data.dart:15,235-245`) | Firestore value | **Firebase Storage** (not Supabase) → Firestore `users.user_id_proof`; `app_users.idproof_imageurl` (`W:11254-11255, 11327-11328`) | all | Upload button only when pending (`W:5766-5770`). See §5 |
| 27 | P2 Emergency Contact | Name | TextFormField | `event_Emegency_Details.emergency_name` (`W:167-168`) | Yes | "Emergency Contact Person Name is required" (`M:209-216`) | — | Firestore `users.event_Emegency_Details.emergency_name`; `app_users.emergy_name`; JSON #58 | all | |
| 28 | P2 | Relationship - Father/Mother/Guardian | TextFormField | `.relationship` (`W:171-172`) | Yes | "Relationship - Father/Mother/Guardian is required" (`M:223-230`) | — | Firestore `.relationship`; `app_users.emergy_relation`; #58 | all | |
| 29 | P2 | Code (hint "+91") | TextFormField, signedDecimal kb, maxLength 5 (`W:6623-6631`) | part before first '-' of `.emergency_phone`, default '+91' (`W:175-181`) | No | none | `+91` | `"<code>-<number>"` → Firestore `.emergency_phone`; `app_users.emergy_contact` (`W:11185, 11322-11323`) | all | |
| 30 | P2 | Contact Number | TextFormField, signedDecimal kb | part after last '-' of `.emergency_phone` (`W:184-187`) | Yes | "Emergency Contact Number is required" (`M:241-248`) | — | with #29 | all | No digit/length check |
| 31 | P2 | Email ID | TextFormField, email kb | `.emergency_email` (`W:190-191`) | Yes | empty → "Emergency Contact email ID is required"; regex `kTextValidatorEmailRegex` fail → "Enter vaild e-mail Address" (`M:255-265`) | — | Firestore `.emergency_email`; `app_users.emergy_email`; #58 | all | |
| 32 | P2 Emergency Address Details | Door No , Address Lane | TextFormField | `.emergency_address_Lane` (`W:194-195`) | Yes | "Door No is required" (`M:272-279`) | — | Firestore `.emergency_address_Lane`; #58 | all | Not in `app_users` columns, only JSON |
| 33 | P2 | Street Address (hint "Street Address..") | TextFormField | `.emergency_streetlane` (`W:198-199`) | Yes | "Streert Name  is required" (`M:286-293`) | — | Firestore; #58 | all | |
| 34 | P2 | City | TextFormField | `.emergency_city` (`W:202-203`) | Yes | "City Name is required" (`M:300-307`) | — | Firestore; #58 | all | |
| 35 | P2 | State/Region | TextFormField | `.emergency_state` (`W:206-207`) | Yes | "Satte/Region is required" (`M:314-321`) | — | Firestore; #58 | all | |
| 36 | P2 | Postal/Zip Code | TextFormField, number kb, maxLength 6 (`W:8286-8297`) | `.emergency_pincode` (`W:210-211`) | Yes | "PinCode  is required" (`M:328-335`) | — | Firestore; #58 | all | |
| 37 | P2 | (country, hint "Select...") | Dropdown `INDIA` / `OTHERS` | `.emergency_country` (no INDIA fallback) (`W:8316-8331`) | — | none | null if never set | `.emergency_country` = #38 text if `OTHERS`, else dropdown value (`W:11207-11214`) | all | |
| 38 | P2 | Enter Country | TextFormField | `.emergency_country` (`W:214-215, 8419-8436`) | No | none | — | see #37 | all, when #37 != `INDIA` (`W:8400-8403`) | Shown also when #37 is null |
| 39 | P2 Driver Profile | Food Preference: Veg ⟷ Non-Veg | Switch | `users.user_detail_profile.isNonVeg` (`W:218-219, 8777-8786`) | — | none | Firestore value | Firestore `user_detail_profile.isNonVeg`; JSON #57; **`event_registrations.isNonVeg`** (`W:11349-11350`) | all | Disabled when `isReadOnly` |
| 40 | P2 | Nationality | TextFormField | `.Nationality` (`W:220-221`) | Yes | "Enter Nationality" (`M:352-359`) | — | Firestore `user_detail_profile.Nationality`; #57 | all | |
| 41 | P2 | Facebook Handle | TextFormField | `.facebook_handle` (`W:224-225`) | No | none | — | Firestore; #57 | all | |
| 42 | P2 | Instagram Handle | TextFormField | `.instagram_handle` (`W:228-229`) | No | none | — | Firestore; #57 | all | |
| 43 | P2 | Racing Since (Year) | TextFormField, text kb (`W:9788-9789`) | `.racing_since` (`W:232-233`) | No | none | — | Firestore; #57 | all | |
| 44 | P2 | No of Races Participated so far | TextFormField, number kb | `.number_of_races_particpated` (`W:236-237`) | No | none | — | Firestore; #57 | all | |
| 45 | P2 | Number of Podiums | TextFormField, number kb | `.no_of_podiums` (`W:240-241`) | No | none | — | Firestore; #57 | all | |
| 46 | P2 | Hobby | TextFormField | `.hobby` (`W:244-245`) | No | none | — | Firestore; #57 | all | |
| 47 | P2 | MotorSport Idol | TextFormField | `.motorsport_idol` (`W:248-249`) | No | none | — | Firestore; #57 | all | |
| 48 | P2 | AIM | TextFormField | `.AIM` (`W:252-253`) | No | none | — | Firestore; #57 | all | |
| 49 | P3 Entrant Team Details "(Enter NA if Not Applicable)" | Team (hint "Choose Team Name" or current team name) | Dropdown, value = team **id**, label = `team_name` | `championship_teams` where `championship_category_id = event_categories.championship_category_id`, order `team_name` (`W:11489-11498, 11653-11692`); initial value `reg.teamName` (a name) | Yes (dialog) | after `formKey1`: `teamNameValue == null` → dialog "Team Name not chosen !!" / "Please choose your Team" (`W:12985-13013`) | `reg.teamName` (DB default `''`) | `event_registrations.teamName` = `psCategoryTeamid` = chosen team's **name** (`W:13027-13028`) | all except `onemake_2w`/`onemake_4w` (page skipped) | Selecting a team overwrites #50, #52, #53 from `championship_teams` (`W:11708-11812`) |
| 50 | P3 | Name Of Entrant / Team Manager | TextFormField | `reg.teamManager` (`W:11899-11903`); team's `teamManager` on select | Yes | "Name Of Entrant / Team Manager is required" (`M:411-418`) | — | `event_registrations.teamManager` (`W:13017-13020`) | not onemake | |
| 51 | P3 | Code | TextFormField, signedDecimal kb, maxLength 5 (`W:12307-12315`) | part before '-' of `reg.teamMangerPhone`, default '+91' (`W:12139-12156`) | No | none | `+91` | `"<code>-<mobile>"` → `event_registrations.teamMangerPhone` (`W:13025-13026`) | not onemake | Not overwritten by team select |
| 52 | P3 | Mobile Number Of Entrant / Team  (hint "Team Manager Contact") | TextFormField, signedDecimal kb | part after last '-' of `reg.teamMangerPhone` (`W:12342-12356`); team's `teamManagerMobile` (after '-') on select | Yes | "Mobile Number Of Entrant / Team  is required" (`M:429-436`) | '' | with #51 | not onemake | |
| 53 | P3 | Email Address Of Entrant / Team | TextFormField, email kb | `reg.teamEmail` (`W:12575-12579`); team's `team_email` on select | Yes | empty → "Email Address Of Entrant / Team is required"; regex fail → "Enter Valid e-mail ID" (`M:442-452`) | — | `event_registrations.team_email` (`W:13021-13024`) | not onemake | |
| 54 | P4 | High Risk Insurance (Min 10 Lakhs) / "Only PDF files are accepted." / "Choose PDF", "Remove PDF" | File picker (`allowedExtensions: ['pdf']`) + PDF viewer | `reg.attachmentLink ?? 'NA'` (set on P0 Next, `W:2553-2558, 2762-2768`) | Yes for Submit | Submit: `psPdfUrl` null/''/'NA' → snackbar "Insurance PDF is yet to be uploaded !!" (`W:13852-13857, 13938-13958`) | 'NA' | Supabase Storage `jk_bucket` → `event_registrations.attachmentLink` on Save (`W:13611-13623`) and Submit (`W:13900-13901`) | all | Choose/Remove only when pending (`W:13240-13243, 13357-13363`). See §5 |
| 55 | P4 Submit (hidden) | Submit → "Event Registration  !" / "Submit the form for Event Entry ? No Further Modification Allowed !" → "Confirm & Submit" | derived | constant | — | — | — | `event_registrations.status = 'submitted'` (`W:13895`) | all | Afterwards P4 shows "Your Form is Submitted - Under Review" / "Registration Approved !!" (`W:13720-13793`) |
| 56 | P4 Submit (hidden) | — | derived | client `getCurrentTimestamp` | — | — | — | `event_registrations.registered_at` (`W:13896-13899`) | all | Overwrites insert time (trigger stamps only on INSERT) |
| 57 | P2 (derived) | — | JSON | `UserDetailsProfileStruct` built from #39-#48 (`W:11143-11178`) | — | — | — | `app_users.user_ProfileDetails` jsonb keys `Nationality, facebook_handle, instagram_handle, racing_since, number_of_races_particpated, no_of_podiums, hobby, motorsport_idol, AIM, isNonVeg` (`W:11329-11331`) | all | `app_users` matched by `id = driverID` (`W:11337-11341`) |
| 58 | P2 (derived) | — | JSON | `UserEmergencyDetailsStruct` from #27-#38 (`W:11179-11215`) | — | — | — | `app_users.user_EmergencyDetails` jsonb keys `emergency_name, emergency_phone, relationship, emergency_email, emergency_address_Lane, emergency_streetlane, emergency_city, emergency_state, emergency_pincode, emergency_country` (`W:11332-11335`); same struct merged into Firestore `users.event_Emegency_Details` (`W:11248-11253`) | all | |

**Field count: 58 rows** (49 user inputs/uploads incl. 2 read-only display rows #7-#8, plus 9 hidden/derived writes #2-#6, #18, #55-#58).

## 3. Category-dependent behaviour
The form reads `event_categories.category_type` for the chosen event + category name (`W:77-87`). Rookie, lot and
number range come from the same `event_categories` row. Team list keys on `event_categories.championship_category_id`.

| Behaviour | `f4` | `touring` | `onemake_4w` | `onemake_2w` | null / missing |
|---|---|---|---|---|---|
| Vehicle Make/Model + Tyre Size (#10-#11) | hidden | **shown + required** (`W:1359, 2647-2692`) | hidden | hidden | hidden |
| ASN label (#12) | "4W …" | "4W …" | "4W …" | **"2W …"** (`W:1800-1808`) | "4W …" |
| Licence number (#14) required | yes | yes | yes | **no** (`W:2694-2704`) | yes |
| Rookie checkbox (#9) | per `hasRookieCategory` | per flag | per flag | per flag | per flag |
| Number page (P1) | shown | shown | shown | shown (lot message if `lot_CompNumber`) | shown |
| Team page (P3) | shown | shown | **skipped**: P2 Next → `animateToPage(4)`, P4 Back → page 2 (`W:11035-11055, 11359-11379, 13451-13471`) | skipped | shown |
| Insurance PDF (P4) | required | required | required | required | required |
| Preview (`PB:58-81`) | type from **`championship_categories`**: rookie shown, vehicle/tyre hidden, number shown, team shown | rookie hidden, vehicle/tyre shown | rookie, vehicle/tyre, team hidden | rookie, vehicle/tyre, **number**, team hidden | everything shown |

Other config:
- **Rookie:** only `event_categories.hasRookieCategory` (`W:88-91, 1222-1226`). In prod: `Formula LBG F4 ROOKIE` and
  `JK Tyre Levitas Cup - Rookie Category` are `true`, all others `false`. Rookie is a checkbox, never set automatically.
- **Number range:** `start_number_min..max` (shown as text `W:3054`; drives both RPCs). All current CTRJKT categories
  1..99. Null range (3 older CTRJKT categories, JKTRF `LGB Formula 4`, `IRL`) → both RPCs return empty lists.
- **Lot numbers:** `lot_CompNumber == true` → no dropdowns, `entry_number = 0` (`W:3807-3825`). Prod: `RE Amateurs`,
  `RE Professionals` in the two 2026 CTRJKT events. `== false` → dropdowns. `null` → see §8 Q3.
- **Teams:** `championship_teams` by `championship_category_id` (`W:11490-11497`). Prod counts: F4 categories 6-7, touring
  11, Levitas Media 1, Levitas Gentleman/Rookie 0, RE 0, `Formula 4 Indian` (older events) 0, JKTRF categories 6 each.
- **Allowed cars / turbo / driver sharing / fuel fee:** not used by the entry form. `event_categories.driver_sharing`
  and `fuel_fee` exist (`lib/backend/supabase/database/tables/event_categories.dart:89-93`) but are not read in `W`/`C`.
  `get_allowed_cars_for_category` is only called by the vehicle scrutiny forms (see §6). No `isTurboAllowed` usage in
  `jk_pages`.
- **Fees / payment:** no fee, late fee or payment step in the JK form (`pLateFeeDate` is accepted by `C:26,36` but
  unused; `eventNote`/`enableNote` accepted by `W:37-38` but unused).
- **null `category_type`** (prod: JKTRF `Indian Formula 4`, `LGB Formula 4`, `IRL`; CTRJKT older events `Formula 4 Indian`
  ×2 and `RE Professionals`/`RE Amateurs` in "Formula 4 Indian racing championship & RE GT Cup Round 1" — the last
  three have `championship_categories.category_type` set to `f4`/`onemake_2w`): treated like F4 — no vehicle/tyre,
  "4W" label, licence required, team page shown. So those older RE categories demand an FMSCI licence and a team even
  though their championship category is `onemake_2w` (and have 0 teams → see §8).

## 4. Supabase reads & writes
| Step | Operation | Table / RPC / API call | Columns / params | file:line |
|---|---|---|---|---|
| Sheet load | SELECT | `event_categories` | `event_id = pEventUD`, order `category_order` asc | `C:74-82` |
| Register | SELECT | `event_registrations` | `driver_id`, `event_id`, `category` (each skipped if null) | `C:304-319` |
| Register confirm | INSERT | `event_registrations` | `driver_id, event_id, category, registered_at, status='pending_submission', championship_id` | `C:370-379` |
| Form load | SELECT | `event_categories` | `event_id`, `category_name` | `W:77-87` |
| Form load | RPC (REST POST) | `get_available_entry_numbers_string` via `SupabaseDBAPIGroup.getUniqueEntryNumberCall` | `p_event_id, p_driver_id, p_category_name` → `text[]` | `W:94-113`; `lib/backend/api_requests/api_calls.dart:316-352` |
| Form load | RPC (REST POST) | `get_category_numbers` via `getcategorynumbersCall` | `p_event_id, p_category_name` → rows `generated_number` | `W:114-134`; `api_calls.dart:280-314` |
| Form body | SELECT single | `event_registrations` | `driver_id, event_id, category` | `W:276-291` |
| Header / P0 | SELECT single ×2 | `events` | `event_uid` | `W:382-388, 491-497` |
| P0 Save & Next | UPDATE | `event_registrations` by `id` | `fmsci_licenseNumber, vehicleModel, issuing_ASN, isRookie, tyre_size` | `W:2727-2761` |
| P1 load | SELECT single | `event_categories` | `event_id, category_name` (`start_number_min/max`, `lot_CompNumber`) | `W:2881-2892` |
| P1 Next (lot) | UPDATE | `event_registrations` by `id` | `entry_number = 0` | `W:3810-3825` |
| P1 Next | UPDATE | `event_registrations` by `id` | `entry_number (int), entry_number_2 (text), entry_number_3 (text)` | `W:3848-3870` |
| P1 Next | Firestore UPDATE | `users/{uid}` | `preffered_entry_number` | `W:3872-3878` |
| P2 Next | Firestore UPDATE | `users/{uid}` | `Address{…}`, `event_Emegency_Details{…}`, `user_id_proof`, `user_detail_profile{…}` (merge, `clearUnsetFields:false`) | `W:11218-11290` |
| P2 Next | UPDATE | `app_users` by `id = driverID` | `address_lane_1, address_lane_2, city, state, zipcode, country, emergy_name, emergy_relation, emergy_contact, emergy_email, idproof_imageurl, user_ProfileDetails, user_EmergencyDetails` | `W:11291-11342` |
| P2 Next | UPDATE | `event_registrations` by `id` | `applicant_city, isNonVeg` | `W:11343-11358` |
| P3 load | SELECT | `championship_teams` | `championship_category_id`, order `team_name` | `W:11490-11498` |
| P3 team select | SELECT | `championship_teams` | `id = teamNameValue` | `W:11693-11702` |
| P3 Next | UPDATE | `event_registrations` by `id` | `teamManager, team_email, teamMangerPhone, teamName` | `W:13014-13037` |
| P4 Save | UPDATE | `event_registrations` by `id` | `attachmentLink` (only if non-empty) | `W:13609-13623` |
| P4 Submit | UPDATE | `event_registrations` by `id` | `status='submitted', registered_at, attachmentLink` | `W:13892-13909` |
| Preview | SELECT | `event_registrations`, `app_users` (`id = driverId`), `event_categories`, `championship_categories` | read only | `PB:36-68` |

DB side effects (catalog query on `pg_trigger`, 2026-11-27): `event_registrations_stamp_times` (BEFORE INSERT/UPDATE:
sets `registered_at = now()` on INSERT only); `trg_entry_number_sync` (AFTER UPDATE OF `entry_number` → updates
`race_results.entry_number`); `trg_seed_race_results_on_approval` (on → `approved`, seeds `race_results` per event race).
No unique index on (`driver_id`,`event_id`,`category`) — only PK and `event_id` index. `status` CHECK allows
`pending_submission | submitted | approved | rejected`.

RPC logic (from `pg_get_functiondef`): `get_available_entry_numbers_string` — if the driver already holds a non-null
`entry_number` in the same championship **and category name** (status pending/submitted/approved) returns only that;
else range minus numbers held by other drivers in same category name, in this event or championship.
`get_category_numbers` — plain `generate_series(min, max)` as text (SECURITY DEFINER).

## 5. Storage uploads
| Upload | Backend | Bucket / root | Path pattern | File types | file:line |
|---|---|---|---|---|---|
| ID proof (#26) | **Firebase Storage** (`uploadData`, `lib/backend/firebase_storage/storage.dart:6-11`) | default Firebase bucket | `users/{firebaseUid}/uploads/{microsecondsSinceEpoch}.{ext}` (`lib/flutter_flow/upload_data.dart:337-351, 393`) | image via camera/gallery, `imageQuality 70`; MIME must be png/jpeg/gif (mp4 also in the allow-list) | `W:5770-5870` |
| Insurance PDF (#54) | **Supabase Storage** (`uploadSupabaseStorageFiles`, `lib/backend/supabase/storage/storage.dart:4-27`) | `jk_bucket` (public) | `05_insurance_pdfs/{microsecondsSinceEpoch}.pdf` | `pdf` extension filter only (no MIME check); public URL stored | `W:13244-13320` |

So `jk_bucket` holds only insurance PDFs; the ID proof is not in Supabase. Old files are never deleted on re-upload or
"Remove PDF".

## 6. Outputs
- **Preview sheet** (`W:13542-13548` → `PB`): Registration (category, rookie, vehicle, tyre, ASN, licence), numbers 1-3,
  applicant (Firestore name/email + `app_users.parentContact`, `bloodGroup`, `gender`, address with Firestore fallback),
  emergency, driver profile, team, documents (ID proof / insurance "Uploaded"/"Not uploaded"). Uses
  `championship_categories.category_type` (`PB:52-73`).
- **Driver entry list page** (`lib/pages/user_pages/function_pages/entry_list/of_entry_list_page/of_entry_list_page_widget.dart:63-70`):
  `event_registrations` with `somOK = true` for event + category; card shows `teamName`
  (`…/entry_card/entry_card_widget.dart:142`, passed at `of_entry_list_page_widget.dart:562-563`).
- **PDF entry lists** `generate_full_event_entry_list.dart` (`view_pdf_entry_lists`, `status != pending_submission`,
  prints `teamName`, `fmsci_licenseNumber`, L29-34, 242-245) and `generate_team_wise_entry_list.dart` (groups by
  `teamName`, L73, 223). Only called from the legacy SOM page `lib/pages/s_o_m_pages/sporting_s_o_m/sporting_s_o_m_widget.dart:672,722`.
- **Vehicle scrutiny form choice (driver side):** `lib/pages/user_pages/user_home_page/user_home_page_widget.dart:710-720`
  reads `championship_categories` by `category_name` only, then `touring` → Touring, `f4` → Open-wheel, `onemake_2w` →
  Two-wheeler, `onemake_4w` → One-make 4W (`user_home_page_widget.dart:1508-1625`). Scrutineer side:
  `with_a_drop_page_widget.dart:1066-1075` (by `category_name` + `chship_id`).
- **Vehicle scrutiny forms** show `reg.teamName` (open_wheel L567, touring L511, onemake4w L565, two_wheeler L506 under
  `lib/pages/user_pages/01_vehicle_scrutiny_pages/`). Open-wheel (L63) and one-make 4W (L65) call
  `get_allowed_cars_for_category(p_registration_id)` — joins `event_registrations.championship_id` + `category` to
  `championship_categories` → `championship_category_cars` → `cars`.
- **All JK vehicle forms write `kart_scrutiny_check`**, so the `prefill_vehicle_scrutiny_details` trigger (copies chassis /
  engine / seat etc. from the driver's latest earlier submitted check in the same championship + category) applies to
  them; it does not read any field from this entry form.
- **Scrutiny sheet PDF/Excel**: fall back to `reg.vehicleModel` when `chassis_make` is empty
  (`lib/custom_code/actions/generate_scrutiny_sheet_pdf.dart:103`, `generate_scrutiny_sheet_excel.dart:96`).
- **race_results**: `entry_number` copied by the two triggers in §4.

## 7. Shared-section candidates
- **Applicant summary (read-only)** — #7.
- **Category + rookie** — #8, #9 (rookie driven by `hasRookieCategory`).
- **Licence / ASN** — #12-#14 (ASN FMSCI/OTHERS + licence number; 2W/4W label variant).
- **Vehicle basics** — #10-#11 (touring only today).
- **Number preference** — #15-#18 (3 options + lot mode, two RPCs).
- **Address** — #19-#25 (same field set twice: permanent and emergency #32-#38 → one address widget used twice).
- **Emergency contact** — #27-#31 (+ address #32-#38).
- **Phone with code** — #29/#30 and #51/#52 (same "code-number" pattern).
- **Driver profile** — #39-#48.
- **Documents** — #26 (image → Firebase) and #54 (PDF → `jk_bucket`).
- **Team / entrant** — #49-#53.
- **Submit / duplicate check / status banner** — #1-#6 (duplicate check + insert), #55-#56 (confirm + submit), status
  labels `W:13718-13848`, Preview.

## 8. Quirks & suspected bugs
Observed only; not fixed.
1. **Two sources of `category_type`.** The form uses `event_categories.category_type`; Preview (`PB:52-68`) and the
   driver's scrutiny-form choice (`user_home_page_widget.dart:710`) use `championship_categories.category_type`. For the
   older CTRJKT event with RE Professionals/Amateurs (`ec_type` null, `cc_type` `onemake_2w`) the form asks for FMSCI
   licence + team page, while Preview and scrutiny treat it as 2W. Preview also shows Rookie for every F4 category and
   hides it for touring/onemake regardless of `hasRookieCategory`, and hides the number section for `onemake_2w` though
   the form shows P1.
2. **Team not really enforced.** Insert leaves `teamName` at DB default `''`; the dropdown starts at `reg.teamName`
   (`W:11659-11661`), so `teamNameValue == ''`, not null → the "Team Name not chosen !!" check (`W:12985`) never fires for
   a new entry, and `teamName` is saved from `psCategoryTeamid` (`''` if untouched). The "Team Name" fallback at
   `W:2773-2783` is dead code (`valueOrDefault` never returns `''`). Dropdown value is a team **id** but the stored/
   prefilled value is a team **name**, so on reopening the selected team is not matched (hint shows the name). Suspected —
   confirm with a widget test.
3. **Silent dead ends on the number page.** Option 1 empty (no range configured, e.g. JKTRF `LGB Formula 4`, `IRL`, older
   `Formula 4 Indian`) → Next does nothing, no message (`W:3843-3847`). `lot_CompNumber == null` → the lot message is shown
   (`W:3122-3127` tests `== false`) but Next takes the non-lot path, `formKey2.currentState` is null → returns silently
   (`W:3835-3842`). Prod JK rows are all non-null today.
4. **Team page with 0 teams** (Levitas Gentleman/Rookie, RE, older `Formula 4 Indian`): only reachable for non-onemake
   types, e.g. `Formula 4 Indian` and the null-type RE categories (see 1) → empty dropdown. Combined with 2 the user can
   still pass. Selecting a team whose `teamManager` or `team_email` is null throws on `!` (`W:11720-11721, 11793-11794`).
5. **Cancel on a picker clears the existing upload.** ID proof: if the picker is dismissed, `psIdProofUrl` is still set
   to `uploadedFileUrl_idProofUpload` (`''` if nothing uploaded this session) (`W:5868-5869`) → previously saved ID proof
   vanishes and P2 Next then says "Upload ID Proof". Same for insurance PDF (`W:13318-13319`); `''` also makes the PDF
   viewer render with an empty URL (`W:13348-13350` checks only `!= 'NA'`). "Remove PDF" only clears local state; the DB
   keeps the old link (Save ignores `''`).
6. **ID proof prefill depends on the wrong call.** `psIdProofUrl` is read from Firestore inside the
   `get_category_numbers` success branch (`W:120-134`); if that RPC fails the user must re-upload. Both RPC parsers use
   `(… as List?)!` and throw if the body isn't a list (`W:102-111, 121-130`).
7. **ID proof goes to Firebase Storage, not `jk_bucket`** (`W:5825`); only the insurance PDF uses `jk_bucket`.
8. **Entry number storage is inconsistent:** `entry_number` int, `entry_number_2` = `'0'` when unchosen, `entry_number_3`
   = `'-'` when unchosen (`W:3851-3861`). Options 2/3 list the full range including numbers taken by others; no check
   that 1/2/3 differ. Lot categories store `entry_number = 0`, which then reaches `race_results` via triggers and is
   treated as "held" by `get_available_entry_numbers_string` for that category in later rounds (lot categories don't use
   the dropdown, so no visible effect today).
9. **Number lock keyed by category name.** The RPC locks a driver's number per championship + `category` text, so a
   renamed category (or the LBG/LGB spelling difference) is a different lock scope.
10. **Category sheet has no "category required" check.** With no category chosen the duplicate query drops the category
    filter (`eqOrNull`) — any existing entry for the event shows "already registered"; otherwise the INSERT sends
    `category: null` into a NOT NULL column (expected to fail with an unhandled error). Double-tapping Confirm can create
    duplicates (no unique constraint).
11. **`registered_at` is overwritten on Submit** with the client clock (`W:13896-13899`), so it records submit time, not
    creation time.
12. **`isReadOnly` vs `status`.** Save/Submit/upload buttons follow `status`, field read-only follows `isReadOnly`. Tyre
    size dropdown (#11) is not disabled in read-only mode (nothing is saved, though). Food switch / rookie use
    `isReadOnly`. Licence field uses `enabled: !isReadOnly` while other fields use `readOnly`.
13. **Country prefill** (#24) can be a stored value outside `INDIA/OTHERS`; emergency country (#37) has no INDIA
    default, so the "Enter Country" field shows when it is null and the saved value is then `null` unless OTHERS/INDIA
    is picked.
14. **Same data written to three places:** Firestore `users`, `app_users` columns, and `app_users` JSON
    (`user_ProfileDetails`, `user_EmergencyDetails`); emergency address only in JSON/Firestore. Profile edits here change
    the driver's global profile, not just this entry.
15. `initState` dereferences `currentUserDocument!` (`W:179, 187, 219`) and the food `Switch` uses
    `foodPreferenceToggleValue!` (`W:8778`) — crash if the Firestore user doc isn't loaded yet.
16. Copy typos shown to users: "Streert Name  is required", "Satte/Region is required", "Enter vaild e-mail Address",
    "PinCode  is required" (`M:289, 317, 262, 331`).
17. FMSCI insurance circular link is hard-coded to a 2025 PDF URL (`W:13416`).
18. Unused inputs: `pLateFeeDate` (`C:26`), `eventNote`/`enableNote` (`W:37-38`); unused local `containerEventsRow`
    (`W:405`, analyzer warning).

## 9. Open questions for the user
1. Which `category_type` should drive the JK form — `event_categories` (form today) or `championship_categories`
   (Preview, scrutiny form choice)? They disagree for the older CTRJKT "F4 & RE GT Cup Round 1" event.
2. Is choosing a team meant to be mandatory for F4/touring? Today it effectively isn't (§8.2). Should `teamName` keep
   storing the team name (entry lists group by it) rather than the team id?
3. For `onemake_2w` (Royal Enfield): should the licence field be hidden rather than optional, and should the number page
   be skipped (Preview hides it; form shows it)?
4. Should the ID proof move to `jk_bucket` (Supabase) or stay in Firebase Storage?
5. Is `registered_at` meant to be the submit time (current behaviour) or the creation time?
6. Number options 2/3: should they exclude taken numbers and each other, and store `NULL` instead of `'0'` / `'-'`?
7. Rookie: is the checkbox the intended source of truth, or should `…ROOKIE` categories set `isRookie = true` automatically?
8. Should editing the entry form keep updating the driver's global profile (Firestore + `app_users`)?
9. The JK form has no fee/payment step, while `event_categories.fuel_fee` / `driver_sharing` exist — are those needed in
   the driver form, or organiser-only?
