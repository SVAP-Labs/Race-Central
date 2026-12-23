# Printable scrutiny sheets — content spec

Owner: `scrutineer` agent. The user supplies what each sheet must contain; this file records it.
Mark each item **confirmed** (user said so) or **open**. Then list gaps against what the code produces.

## Sheets in the app today
| Sheet | Code | Format |
|---|---|---|
| Scrutiny sheet | `lib/custom_code/actions/generate_scrutiny_sheet_pdf.dart` ("v7") | PDF, 2 pages A4 |
| Scrutiny sheet | `lib/custom_code/actions/generate_scrutiny_sheet_excel.dart` ("x2") | Excel, 1 sheet A1:L49, break after row 34 |
| Weighment sheet | `lib/custom_code/actions/generate_weighment_sheet.dart` | PDF |
| Seal summary | `lib/pages/scruitneer_pages/seal_summary_page/` | screen (print?) — open |

Called from the hub with only `registrationId`; both actions pick the layout from `category_type`
(`lib/custom_code/scrutiny_sheet_spec.dart`: F4 sheet for `f4`, otherwise Touring). The SC2 per-type plans below
are history where the 2026-12-03 templates differ.

---
## 2026-12-03 — user templates (CONFIRMED, supersede the per-type plans below)
- F4 sheet = "4W Racing LGB 1300 & LGB F4 Scrutiny Check Sheet 2026 (AK).xlsx" for every `f4` category,
  any organiser. Touring sheet = "4W Racing Touring Cars Scrutiny Check Sheet 2026 (AK).xlsx" for
  `touring` + Levitas, any organiser; 2W + karting templates come later (until then: Touring sheet).
- Built in `lib/custom_code/scrutiny_sheet_spec.dart` (items, columns, signature order).
- User 2026-12-03: header = category NAME (no category boxes); check items ticked ONLY when
  `passed` (scrutiny OK), none otherwise (replaces rule 2's per-item fallback).
- Answered: Q1 split homologation no / make; Q2 Levitas uses Touring (turbo seal row as Touring); Q3
  no type → Touring; Q5 fixed (items read by form column); Q6 template headers kept.

# SC2 — Scrutiny sheet per JK category type (user 2026-11-30)
Karting sheet = separate later work point (not specified here).

## Rules for ALL sheets (confirmed by user 2026-11-30)
1. "Documentation: OK" box always ticked (PDF `d.box(true)`; Excel text `☑ OK ☐ Pending`) is CORRECT: sheets are made only for approved entries.
2. Vehicle `kart_scrutiny_check.passed = true` -> every check item printed ticked (OK). KEEP. (If `passed` is false the item's own `chk_*` column decides.)
3. Chief Scrutineer signature box (page 1 and page 2) and Technical Delegate box stay BLANK.
4. Frame/banner/header/signature blocks identical to Touring: banner row (events.eventBanner), event name + Round (events.event_name, round_number), "PRE - Event Scrutiny Check Sheet" + category (event_registrations.category), Documentation row, Competitor Name (app_users.name), Blood Group (app_users.bloodGroup), Competition Number (event_registrations.entry_number), values in blue bold, labels plain.
5. Page 1 signatures: Competitor = `driver_scrutiny.driverSignature` image; Chief Scrutineer blank; Scrutineer = `kart_scrutiny_check.scruitneerSign` image + `kart_scrutiny_check.scrutinised_by` name. Page 1 remarks = `kart_scrutiny_check.remarks`. Page 2 remarks = `driver_scrutiny.remarks`; page 2 signatures: Scrutineer (name only, `driver_scrutiny.scrutinised_by`, no image: driver_scrutiny has no scrutineer-signature column), Competitor (driverSignature image), Chief Scrutineer blank, Technical Delegate blank.
6. File name `COMP<entry no, 2 digits>_<category short code>` unchanged.
7. Layout chosen by `event_categories.category_type` (join: `event_categories.event_id = event_registrations.event_id AND category_name = event_registrations.category`). NULL/unknown type (45 of 72 categories are NULL, all older events) -> fall back to the Touring sheet unchanged (open: confirm).

Check-list tick rule for new sheets: tick = `passed` OR the chk column the form saves for that item (table per type below). Column mapping is by FORM ITEM (not by the Touring sheet's position order).

## 1. Touring (`touring`: ITC, IJTC, ISTC, Super Stock) — CURRENT, KEEP UNCHANGED
Source rows: kart = `kart_scrutiny_check` (by `event_registrations.kartScrutiny_id`), suit = `driver_scrutiny` (by `driverScrutiny_id`).

Page 1 (pair rows, left label -> source | right label -> source):
- Make & Model -> `chassis_make` after stripping a leading 4–8 digit number (fallback `event_registrations.vehicleModel`) | Ballast -> `ballast_weight` + " kgs" if `ballast_available`, else "0 kgs"
- FMSCI Homologation No -> leading number of `chassis_make` | Minimum weight -> `exhaust_org_seal`
- Cubic Capacity -> `exhaust_Rotax_No` (+" cc" when numeric) | Turbo/Restrictor Seal No -> `spare_engine_number`
- Engine No -> `main_engine_number` | Engine Seal No -> `main_engine_seal_number`
- Chassis No -> `chassis_number` | Gearbox Seal No -> `spare_engine_seal_number`
- Not printed although the form records them: turbo switch (`spare_engine_shared`), Swapped Engine (`spare_engine_shared_with`), seat/belt (go to page 2).

Page 1 check list: 24 slots, S.NO 1–12 left ("Asst Scrutineer checks"), 13–24 right ("Chief Scrutineer checks"); items 23–24 blank. OK column ticked, "Not OK" column always empty. PDF/Excel read `chk_*` by column position `chkCols[n-1]`:
| # | Sheet label | Column read | Label of the Touring FORM item that writes that column |
|---|---|---|---|
| 1 | Competition No sticker | chk_chassis | Rear View Mirrors |
| 2 | Competitor name sticker | chk_axle | Competition Name Sticker |
| 3 | Advertisement sticker | chk_wheels | Emergency cut off sticker |
| 4 | Emergency cut off sticker | chk_steering | Advertisment sticker |
| 5 | Rear view mirror | chk_seat_fitment | Seat Fixing - no cracks |
| 6 | Wind screen wash & wipe | chk_bodyworks | Roll bar construction |
| 7 | Starter | chk_bumper_front_fairing | Roll bar padding |
| 8 | Circuit breaker | chk_exhaust | Starter |
| 9 | Towing Eye & Arrow marking | chk_carburetor | Window glass safety flim |
| 10 | Driver door openable IN & OUT | chk_battery | Battery fixing |
| 11 | Window glass safety film | chk_kill_switch | Kill Switch - Circuit Breaker |
| 12 | Wind screen lamination | chk_racing_nos | Competition No sticker |
| 13 | Seat fixing | chk_fuel_lines | Fuel hose and clips |
| 14 | Seat belt fixing & condition | chk_transponder | Windscreen wash & wipe |
| 15 | Rollcage construction | chk_chain_guard | Oil catch can |
| 16 | Roll bar padding | chk_ballast_fix | Ballast fixing |
| 17 | Fire extinguisher fixing & validity | chk_seat_mount | Seat belt fixing & condition |
| 18 | Ballast fixing | chk_18 | Wind screen lamination |
| 19 | Fuel hose & clips | chk_19 | Towing Eye & Arrow Marking |
| 20 | Battery fixing is it secure | chk_20 | Driver door openable IN & OUT |
| 21 | Fire wall & Bulk head | chk_21 | Fire wall & Bulk head |
| 22 | Oil catch can | chk_22 | Fire extinguisher fixing & Validity |
FINDING: sheet labels and form labels do not line up per column (only #21 matches). Invisible while `passed=true` (everything ticked, rule 2); wrong ticks would show for a not-passed vehicle. Not changed (user: keep Touring as is).

Page 2 gear (label | standard column | serial column; right half likewise): Seat `seatStandard` / `seatSerialNumber` | Protective Clothing `overalls_standard` / `overalls_serial_number`; Seat Belt `seatBeltStandard` / `exhaust_serial_Num` | Under garments `undergarments_standard` (no serial); Helmet `helmet_standard` / `helmet_serial_number` | Gloves `gloves_standard` / `gloves_serial_number` (never written -> no serial line); FHR `body_protection_standard` / `body_protection_serial_number` | Shoe `shoes_standard` / `shoes_serial_number` (never written); Balaclava `balaclava_standard` | Socks `socks_standard`.
Touring form -> the checks are the 22 chk slots above; it also records Swapped Engine (IJTC) and turbo switch.

## 2. F4 (`f4`: Formula LGB F4, F4 Rookie, F1300 Novice Cup) — form `open_wheel_vehicle_scrutiny`
Page 1 detail boxes = form fields, form labels, columns the form saves (save at widget L5180):
| Form label | Column | Notes |
|---|---|---|
| FMSCI Homologation No / Make & Model | `chassis_make` | ONE read-only field prefilled from RPC `get_allowed_cars_for_category` (`homologation_nameno`); print as one box, do NOT regex-split (open: format of the value) |
| Chassis Number | `chassis_number` | |
| Cubic Capacity (cm³) | `exhaust_Rotax_No` | + " cc" when numeric (as Touring) |
| Vehicle Min Weight (Kgs) | `exhaust_org_seal` | |
| Engine Number | `main_engine_number` | |
| Engine Seal No. | `main_engine_seal_number` | |
| Engine ECU Number | `spare_engine_number` | replaces Touring "Turbo/Restrictor Seal No" |
| Gear Box Seal No. | `spare_engine_seal_number` | |
| Do you have a Ballast? / Total Weight of Ballast (kg) | `ballast_available` / `ballast_weight` | print "<w> kgs" or "0 kgs" as Touring |
Drop: FMSCI homologation as separate box, turbo seal, swapped engine (form has none). The F4 save also writes `spare_engine_shared_with` from a homologation controller that has no widget (never shown; do not read).
Check list (16 items, form order -> column; chk_18..22 unused, `chk_transponder` hard-coded false): 1 Rear View Mirrors `chk_chassis`; 2 Competition No sticker `chk_racing_nos`; 3 Competition Name Sticker `chk_axle`; 4 Emergency cut off sticker `chk_wheels`; 5 Advertisment sticker `chk_steering`; 6 Seat Fixing - no cracks `chk_seat_fitment`; 7 Seat belt fixing & condition `chk_seat_mount`; 8 Roll bar construction `chk_bodyworks`; 9 Driver helmet (2" clearance) `chk_bumper_front_fairing`; 10 Starter `chk_exhaust`; 11 Brake/Rain Light `chk_carburetor`; 12 Battery - securely fixed `chk_battery`; 13 Fuel hose and hose clips `chk_fuel_lines`; 14 Oil catch can `chk_chain_guard`; 15 Ballast fixing `chk_ballast_fix`; 16 Kill Switch - Circuit Breaker Working `chk_kill_switch`. Layout 8 left + 8 right, S.NO 1–16.
Page 2 (adult driver form `adult_driver_scrutinycheck`, save at L3230/L3479): same rows/columns as Touring page 2 (Seat, Seat Belt from the vehicle row; Helmet, FHR, Protective Clothing, Under garments, Gloves, Shoe, Balaclava, Socks from `driver_scrutiny`). Form labels: HELMET, FHR, PROTECTIVE CLOTHING, BALACLAVA, UNDERGARMENTS, GLOVES, SHOES, SOCKS. Gloves/shoes have standard only (serial columns never written).

## 3. One-make 4W — Levitas Cup (`onemake_4w`) — form `onemake4_w_scrutiny_form` (save L5894)
Page 1:
| Form label | Column | Notes |
|---|---|---|
| FMSCI Homologation No / Make & Model | `chassis_make` | one read-only field from the RPC, as F4 (print one box) |
| Chassis Number | `chassis_number` | |
| Cubic Capacity (cm³) | `exhaust_Rotax_No` | |
| Vehicle Min Required Weight (Kgs) | `exhaust_org_seal` | |
| Engine Number | `main_engine_number` | |
| Engine Marking/Seal No. | `main_engine_seal_number` | |
| Turbo Marking/Seal No | `spare_engine_number` | form shows it only when its turbo switch (category `isTurboAllowed`) is on; the switch itself is NOT saved (save writes `spare_engine_shared=false`) -> print row only if the column is non-empty (open) |
| GearBox Marking/ Seal No. | `spare_engine_seal_number` | |
| Ballast Y/N + weight | `ballast_available` / `ballast_weight` | as F4 |
No FMSCI separate box, no swapped engine; turbo "Is Vehicle Turbo Equipped" not printable (not persisted).
Check list (22, same slot order as Touring form; labels from the form): 1 Rear View Mirrors `chk_chassis`; 2 Competition No sticker `chk_racing_nos`; 3 Competition Name Sticker `chk_axle`; 4 Emergency cut off sticker `chk_wheels`; 5 Advertisment sticker `chk_steering`; 6 Seat Fixing - no cracks `chk_seat_fitment`; 7 Seat belt fixing & condition `chk_seat_mount`; 8 Roll bar construction `chk_bodyworks`; 9 Roll bar padding `chk_bumper_front_fairing`; 10 Starter `chk_exhaust`; 11 Window glass safety flim `chk_carburetor`; 12 Battery fixing is it secure `chk_battery`; 13 Fuel hose and hose clips `chk_fuel_lines`; 14 Oil catch can `chk_chain_guard`; 15 Ballast fixing `chk_ballast_fix`; 16 Kill Switch - Circuit Breaker Working `chk_kill_switch`; 17 Windscreen wash & wipe `chk_transponder`; 18 Wind screen lamination `chk_18`; 19 Towing Eye & Arrow Marking `chk_19`; 20 Driver door openable IN & OUT `chk_20`; 21 Fire wall & Bulk head `chk_21`; 22 Fire extinguisher fixing & Validity `chk_22`. Layout 11 + 11, S.NO 1–22.
Page 2: identical to F4 (adult driver form + Seat/Seat Belt from `seatStandard`, `seatSerialNumber`, `seatBeltStandard`, `exhaust_serial_Num` — the 1M4W form records both).

## 4. One-make 2W — Royal Enfield Continental GT Cup (`onemake_2w`) — forms `two_wheeler_scrutiny` (save L4671) + `two_wheel_driver_scrutinycheck`
Page 1 (the 2W vehicle form records only these 4):
| Form label | Column | Notes |
|---|---|---|
| Make & Model | `chassis_make` | dropdown of homologated 2W vehicles (stores the homologation no string); print raw, no regex split |
| Chassis Number | `chassis_number` | |
| Engine Number | `main_engine_number` | |
| Engine Seal No (if applicable) | `main_engine_seal_number` | |
Drop everything else: ballast (weight box is shown but never saved), CC, min weight, turbo/gearbox seal, FMSCI, ECU. Seat/seat belt not on the form -> no such rows.
Check list (22, form labels as written; column = same slot order as Touring form): 1 Lever Protector `chk_chassis`; 2 Comp No sticker. `chk_racing_nos`; 3 Effective BRAKE `chk_axle`; 4 Tyre Condition (No Retread) `chk_wheels`; 5 Spokes / Alloy Wheels `chk_steering`; 6 Lever Max Length 200mm & Balls Min 19mm Dia `chk_seat_fitment`; 7 Throttle Self closing `chk_seat_mount`; 8 MUDGUARD Rear/Front `chk_bodyworks`; 9 Exhaust pipe end `chk_bumper_front_fairing`; 10 Handle Bar Min width 50 MC `chk_exhaust`; 11 Turning Angle 20 deg either side `chk_carburetor`; 12 Min gap with body & tank 30MM `chk_battery`; 13 Foot Rest `chk_fuel_lines`; 14 At 50 deg inclination from Ground check parts touching `chk_chain_guard`; 15 Taping H/L, T/L, P/L `chk_ballast_fix`; 16 Lower Fairing to Hold OIL `chk_kill_switch`; 17 SPEEDO (May be Remove) `chk_transponder`; 18 B/L Switch `chk_18`; 19 Chain Lock Direction `chk_19`; 20 Chain guard check `chk_20`; 21 Side stand remove /Horn disconnect `chk_21`; 22 Extra fitting (To be Removed) `chk_22`. Some items have sub-lines in the form (e.g. "Each 15*9 cm . Thick 2.5mm", "Front and Rear Brake") — open whether to print them. 11 + 11.
Page 2 (`two_wheel_driver_scrutinycheck`, write via `twoWheelGearData`, DS14 fixed 2026-11-29): rows Helmet `helmet_standard` / `helmet_serial_number`; Padding / Armor (form label; sheet touring calls it FHR) `body_protection_standard` / `body_protection_serial_number`; Overalls Suit `overalls_standard` / `overalls_serial_number`; Gloves `gloves_standard` (no serial); Shoes `shoes_standard` (no serial). No Seat, Seat Belt, Balaclava, Socks, Under garments rows.
Caveat: 2W driver rows saved BEFORE the DS14 fix hold wrong data (serial columns = standard text, `gloves_standard` = shoes text); never repaired. Approx 3 submitted rows at 2026-11-29.

## Excel action vs PDF
Same data mapping, same derived values (regex split, ballast, cc), same `chkCols`, same labels, same Touring-only layout. Fixed grid: columns A..L, rows 1..49 hard-coded (`s.put('A10:C10' ...)`), pair rows 10–14, check rows 17–28 (12+12), gear rows 38–42, page break after row 34 (`rowBreaks brk id=34`), `dimension A1:L49`, print area `$A$1:$L$49`, `sheetData()` loops 1..49, `_xlRowHeight(row)` fixed table, image anchors at rows 2/36/33/47. Differences from PDF: only rendering (Excel prints `☑ OK ☐ Pending` text; ticks are "✓"). To get the same result per type the Excel needs: a per-type sheet definition (pair-row list, check-item list, gear-row list) so row numbers are computed (check rows 8 for F4, 11 for 1M4W/2W; pair rows 4–6; gear rows 3–5), computed row heights, break row, print area, dimension, drawing anchor rows; plus the `category_type` lookup. Recommended: one shared definition (labels + source columns per type) consumed by both PDF and Excel so they cannot drift (flutter-dev; qa to pin Touring output before the change).

## Open questions for the user
1. F4/Levitas Make & Model value format from RPC `homologation_nameno`: single box OK (no separate FMSCI box)?
2. Levitas turbo seal: print only if a value exists (turbo switch isn't saved)?
3. Fallback when `category_type` is NULL (older events): Touring sheet unchanged?
4. 2W: print the sub-lines of checklist items (e.g. "Each 15*9 cm . Thick 2.5mm")? Page 2 "Padding / Armor" label OK instead of "FHR"?
5. Touring only: sheet labels vs form columns mismatch (table above) — leave as is (harmless while passed=true)?
6. Check list split headers "Asst Scrutineer checks / Chief Scrutineer checks" kept for the new sheets (touring template wording)?
7. Sheets for entries where `passed=false` (hub lists `somOK`, not `approved`): ticks then follow the chk columns — acceptable?

Championship agent to consult: `jk-championship` (all four types).

---
## Weighment sheet (WS4, user 2026-12-06 — CONFIRMED)
PDF, one A4 portrait page per ticked race, approved entries only, sorted by entry number.
Columns: S.No | Comp No | Name | Min Weight (kgs) | Meas Weight (kgs) | Signature. Measured weight is
written on paper only (never saved).
Min Weight per entry (generic, never by category name; rules in `lib/custom_code/weighment_sheet_helpers.dart`):
1. `event_categories.min_weight` > 0 for the entry's category → that value.
2. else, category_type f4 / touring / onemake_4w only → `kart_scrutiny_check.exhaust_org_seal` of the
   entry (VC1 misuse; karting = seal number, never read; 2W forms don't record it).
3. else blank (by hand). Printed as a plain number ("1030 Kg" → 1030, max 2 decimals); unparseable → blank.
Header "Minimum Weight: <v> kgs" only when every row on the page has the same value; otherwise no label.
