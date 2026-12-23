# TA1 tyre lots on the scrutineer side - SPEC (2026-12-06, built; section 9 = current status)
Sources: decisions.md TA1 (user answers 2026-12-06), organiser bundle `.claude/reference/organiser_tyre_lots_bundle.md`
(store L187-512, widget `_tryAdd` L675, camera L760-, lookup L1285-, assign picker L2630-), live DB read-only.
Built 2026-12-06 (section 9). Keep logic, drop Riverpod: one plain `ChangeNotifier`/repository + pure helpers (testable).

## 1. Entry point
- Landing card (`scruitneer_landing_widget.dart` ~L400-560) has "Weighment" and "Scrutiny Check" buttons per event.
  Add a third button "Tyres" (same style), shown only when `EventsRow.eventType` (`events."eventType"`, PG enum
  Karting / Karting_IAME / Racing / Rally) is in ONE constant `kTyreLotEventTypes = {'Karting','Karting_IAME'}`.
- Opens ONE new route `TyreLotsPage(eventID)`, `allowedRoles: [Scruitneer]` (update nav_route_table_test). Page has 4 tabs:
  Register | Assign | Check | Lots (list+search). Sealing/hub untouched. Phone width OK (unlike sealing): scanning is phone-first.
- Dependency `mobile_scanner: 7.5.0` (exact pin) added to pubspec (built, section 9): release-platform checked it 2026-12-06 = GO (web + apk build OK, +~10 MB universal APK, iOS min 12 vs our 15, web loads zxing from unpkg.com, needs https); add it when building; CAMERA permission + iOS usage text already exist
  (iOS text mentions photos only: reword to include barcode scanning, user approval, Mac-only check).

## 2. Register lots (port of `TyreLotsStore.createLot`)
- Form: Category (dropdown from `event_categories` of the event, `category_name`, order `category_order`; required),
  Lot number (trim, required), batches 1..3, each 1..4 tyres, Race|Practice chosen when the batch is added (dialog).
- Scan input: camera (mobile_scanner; per-code 2 s cooldown; process all codes in frame; auto-close at full lot; web camera
  permission hint) and scanner gun = focused text field, trim, submit on Enter, refocus after each scan.
- Reject messages (keep wording): "Choose a category." / "Enter a lot number." / "Add at least one batch." / "Add a batch first -
  choose Race or Practice." / "Batch N is full (4 tyres) - add the next batch." / "All 3 batches are full." / "Tyre X is already
  scanned into this lot." / "Tyre X already belongs to lot "L"." (barcode unique per EVENT, exact trimmed match) / "Lot "L" already
  exists in CAT." (lot no unique per event+category, trim + case-insensitive) / "Batch N has no tyres scanned." / "Choose Race or
  Practice for batch N." / "One of these barcodes is already registered for this event." (23505 on `tyre_lot_tyres_event_id_barcode_key`).
- Writes: insert `tyre_lots` {event_id, lot_number, category} then per tyre insert `tyre_lot_tyres` {lot_id, event_id, barcode,
  position (1..4 within batch), batch_no, allocation}. Any failure -> delete the new lot (tyres cascade) so no half lot. Prefer one
  bulk insert for tyres (organiser inserts one by one). Not transactional: same as organiser.
- Delete lot: blocked when `assigned_comp_no` or `assigned_driver` non-empty ("This lot is assigned to a driver and cannot be deleted.");
  confirm dialog. Registered-lots list: search over lot no, category, comp no, driver, any barcode; assigned first, then lot no; expand
  to show batches with Race/Practice + barcodes.
- Reload event data on open and after each write (several scrutineers may work on one event: stale in-memory checks must be backed
  by the DB constraints above).

## 3. Assign (3-4 h after registering; manual)
- Left: approved entries `event_registrations` (event_id, `status='approved'`) grouped by `category`, sorted by `entry_number`, row =
  comp no + driver name (name from `app_users` via registration user id, same lookup as `scrutiny_hub_data.dart` `driverNameById`)
  + the lot(s) already assigned. Right/picker: only lots with NO assignment and the SAME category as the entry (case/space-insensitive
  compare, see facts), search by lot no. A comp no may hold several lots (see Qs).
- Write (`tyre_lots` update by id): `assigned_comp_no` = `entry_number.toString()` (no zero padding), `assigned_driver` = driver name text
  (snapshot), `assigned_at` = now UTC. Guard: update `.eq('id',id).isFilter('assigned_comp_no',null)` and check a row came back;
  if 0 rows -> "This lot was just assigned to someone else" and reload (organiser overwrites silently).
- Unassign: set the three columns to null, confirm dialog. Delete stays blocked while assigned.

## 4. Cross-check (scrutineer on track)
- Input: comp no (typed or picked from approved list) then scan tyres (camera or gun) one after another. Per tyre result card:
  OK (tyre is in a lot assigned to this comp no) | WRONG (tyre belongs to lot assigned to comp X, driver name; or lot not assigned
  yet: say "lot L, not assigned") | UNKNOWN (barcode not in any lot of this event). Colours: green/red/amber from theme tokens.
  Session list of scanned tyres with results; no Practice/Race rule yet (user: wrong competitor only).
- Lookup "who has this": one box, barcode or lot number; barcode exact first, then lot no (case-insens.); if the lot no exists in
  several categories show all hits with category. Result: lot, category, batches, comp no, driver. Engine seals: ON HOLD, excluded.

## 5. Driver view (Race Day "Allocated Tyres", `user_home_page_widget.dart` ~L1890; today shows info message `kTyreAllocationMissingMessage`)
- Read-only. Shows only the driver's own entries of that event: match `tyre_lots.assigned_comp_no` = the driver's approved
  registration `entry_number::text`, `event_id`, same category. Per lot: lot number, category, per batch Race/Practice + tyre count;
  barcodes optional (suggest show). Empty: "No tyres have been allocated to you yet." (styled showAppMessage). If the driver has no
  approved entry for the event: same message. Multiple entries (two categories): group per entry. No edit, no delete.
- RLS is open, so the driver app can filter client-side by comp no; never list other competitors' lots.

## 6. Tyre allocation sheet (PDF, scrutineer side) - NEEDS USER SAMPLE
Proposal (organiser note: BATCH column = lot numbers per comp no + category): header event name/date; grouped by category; columns
S.No | Comp No | Driver | BATCH (lot numbers assigned to that comp no, comma separated; optional second line per batch Race/Practice) |
Signature. Rows = approved entries by `entry_number`, blank BATCH when unassigned. One page set per category; A4 portrait; same
`pdf`/`printing` stack as weighment sheet. Open: Excel too? Barcodes printed? Practice/Race split in the column?

## 7. Live data facts (read-only SELECT 2026-12-06; no personal rows read)
- Only 4 events have lots (all `Karting`, MECO Rounds 3-6): 199/206/202/211 lots; assigned 64/70/63/70; tyres 980/588/801/849.
  No `Karting_IAME` event has lots yet.
- `tyre_lots.category` is the plain category text: JuniorMAX, MicroMAX, MiniMAX, SeniorMAX. 0 null categories. It matches
  `event_categories.category_name` AND `event_registrations.category` EXACTLY in every group (also case-insensitively). Still
  compare trim+lower-case (cheap, matches organiser lot-number rule); UI shows the stored text.
- `assigned_comp_no` is text of the integer `entry_number` without padding ('7', '12', '123'; 1-2 chars MicroMAX/MiniMAX, 3 chars Junior/Senior).
  No leading zeros, no spaces, no letters. Every assigned lot's comp no exists as a registration in that event; 2 assigned lots (Rounds 4
  and 5, one each) do NOT match an APPROVED entry of the same category (entry since changed/withdrawn): cross-check must still resolve by
  lot, show the stored driver text. 3 assigned lots in Round 3 have `assigned_driver` NULL: always fall back to the registration name.
  One comp no carries at most one lot in these events (comps = assigned lots), but nothing forbids more.
- Lot numbers repeat across categories (59-75 per event) and numeric lots are ~35%; lot number alone is not unique: always pair with category.
- Allocation values: 'Race', 'Practice' and NULL (Round 3 has NULL tyres = legacy pre-batch rows; treat as "unspecified").
- Round 5 has 64 lots with NO tyre rows (lots_no_tyres) - lot-only records; cross-check on those can only work by lot number.
- Max 8 tyres in a lot in data (app limit 12). No duplicate barcodes, no padded barcodes.
- DB: `UNIQUE(event_id,barcode)`, UNIQUE INDEX (event_id,category,lot_number) (NULL categories not enforced: app must require category),
  FK `lot_id ON DELETE CASCADE`, RLS "rw" `USING(true)`. `tyre_lots` has NO updated_at / assigned_by. Dart table `tyre_lots.dart` exists
  here (non-null `eventId`, `lotNumber`); `tyre_lot_tyres.dart` exists too - verify it has batch_no/allocation before use (add if missing).
- `event_categories.lot_CompNumber` (boolean) and `tyre_fee` exist: meaning unclear (maybe "lot = comp no" categories); ask user.
- The organiser app keeps writing the same tables until its pages are removed: both apps must keep the same text formats above.

## 8. Open questions for the user
1. Can one comp no hold more than one lot (Race lot + Practice lot)? Assign picker: allow several, or one only?
2. Driver view: show barcodes, or only lot numbers + Race/Practice?
3. Allocation sheet: please send the sample; Excel needed too? One sheet per category or per event?
4. Legacy lots without tyres / NULL allocation: show as-is? Should the app block "assign" for lots with no tyres?
5. Who may delete a registered lot - any scrutineer, only before assignment (organiser rule)? Allow edit of a lot (add/remove tyre)?
6. Unknown tyre in cross-check: offer "register now"? (Spec says no.) Wrong-comp: should the app log scans (needs a new table)? Spec: no log.
7. What are `lot_CompNumber` and `tyre_fee` on `event_categories` for?
8. Race Day button: show to drivers only when the event has lots assigned, or always (as today)?
9. iOS camera usage text: OK to reword to include barcode scanning (Mac check)?
10. Karting only for now: confirm `Racing` events (JK) stay out; `Karting_IAME` has no lots yet - test with Winter Cup.

## 9. STATUS 2026-12-06 - BUILT, verified by scrutineer agent (OK with notes)
- Answers applied (decisions.md TA1): several lots per comp no, driver view shows barcodes, sheet on hold, no register-now/no log, Tyres hidden on native iOS (web keeps it), quick "Scan to check" FAB, delete only unassigned (route is Scruitneer-only), no lot edit. Q7 (`lot_CompNumber`, `tyre_fee`) still unanswered.
- Code: `lib/pages/scruitneer_pages/tyre_lots_page/` (helpers = pure rules, data = TyreLotsStore + reads, tabs, scan dialog, widgets), `user_home_page/driver_tyres_sheet.dart`. DB compat checked live: unique indexes `tyre_lot_tyres_event_id_barcode_key` + `tyre_lots_event_cat_lot_key` match the error mapping; writes use same formats as organiser (trimmed lot/category, comp no unpadded, allocation Race/Practice, batch_no, position).
- Open notes: (1) Check tab with a comp no that exists in 2 categories checks by comp no only until a category chip is picked (can show OK for the other category's lot); (2) typed comp no "07" does not match "7"; (3) createLot proceeds if the pre-save reload fails (DB indexes still guard); (4) rollback failure after partial insert is swallowed silently.
