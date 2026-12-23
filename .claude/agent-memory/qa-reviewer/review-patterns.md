---
name: review-patterns
description: Recurring regression patterns found in Race Central code reviews (FF refactors, caching, routing, auth, layout/a11y, fonts, null-safety, uploads, wrap passes) and diff tricks to spot them
metadata:
  type: feedback
---

Recurring problems seen in reviews; check for them on every similar change.
**Why:** each one slipped into a real diff at least once (dates in brackets).
**How to apply:** use as a checklist when the diff touches the named area.

## Futures / caching
- Future moved from build() to initState/model cache: grep the page for `safeSetState` (sheet `.then`, taps) that previously re-ran the query; check whether a refetch was needed.
- Caching `x ??= query()` removes retry-on-rebuild: a failed `queryRows` then spins forever. `querySingleRow` swallows errors -> [] (row-missing page instead; also after a failed reload post-save) (2026-11-29).
- Cached row future + `_refresh` after save: a failed re-read (`querySingleRow` -> []) makes `status` null -> form locked (`registrationFormLocked(null)` true) with no message, and no Save to retry (MECO 2026-12-05).
- "Cached futures" changes often cover only the outer query: grep every `Table().query` inside `future:` (JK 2026-11-29).
- FutureBuilder given a NEW future keeps old `data` -> refreshing after save doesn't flash a spinner.
- `setState(() => x = someFuture)` trips the "callback returned a Future" assert; a `catch (_)` hides it (2026-11-28).
- `eqOrNull('id', val)` with null val drops the filter (unfiltered query / update of every row). Check dropdown onChanged and route-param ids.
- Event info pages pattern (PG 11, 2026-12-06): future in initState only if `hasEventInfoId(id)`, else missing card; `queryRows(limit:1)` instead of `querySingleRow` so errors surface. Leftover check: nested FutureBuilders deeper in the same page.

## Routing (go_router 12)
- `go` back to a page under a pushed page REUSES its State -> model caches not reloaded. pageBuilder re-runs for every stack match on each delegate notify -> didUpdateWidget reload hook works and can't loop.
- REAL web browser back is not a pop: pushed route future never completes -> `await pushNamed(); reload()` never reloads, awaiting FFButton stays spinning. Fix pattern: `HubFormLauncher` (push not awaited) + didUpdateWidget.
- Cross-role pages embedding the other role's nav bar (user-events-list reached by scrutineers). Scrutiny form submit -> `/user-events-list` sits in the non-Scrutineer branch: verify by indentation of the role `if`.

## Auth
- `prepareAuthEvent()` only right before a real auth call (else it swallows the next auth change).
- Email trimming consistent across Login/Create/Forgot.
- Firebase `user.delete()` signs out itself -> router redirects before code after `await` runs: guard with `context.mounted`.
- Hold/release of `notifyOnAuthChange`: router `update()` is fed by `authStateChanges()` only (fires on uid change, NOT on reauth/token refresh) and resets the flag to true after every event. So a hold must be set right before the call that changes uid and released manually on failure (A3 per-attempt hold in `account_delete_flow.dart`, 2026-11-30). A second signOut after delete emits no event -> flag stays false until next login (pre-existing, harmless: login calls prepareAuthEvent itself).

## Layout
- FF `Row(min) > Builder` children get unbounded width: return `Flexible` from the Builder.
- Wrapping an FF Column in SingleChildScrollView: grep the column for Expanded/Spacer/Flexible and fixed `height: MediaQuery...` children (unbounded height).
- `SingleChildScrollView` non-positioned in a `Stack` shrinks to content (RefreshIndicator area too small).
- FF entry pages `Column > SingleChildScrollView > [0.1h banner, 0.9h container]` overflow; insert new things INSIDE the 0.9h container.
- Adding a fixed-width child to an FF row with `0.4*MediaQuery.width` boxes: sum the fixed widths vs width minus paddings; a `Spacer` doesn't help (gets 0). 2026-11-30 hub card header + 40px menu overflowed below ~397px. Verify with a throwaway replica test (SizedBox placeholders) in test/tmp_*, then delete it.
- Row(max, spaceBetween) -> Wrap(alignment: spaceBetween): a Wrap under LOOSE width (parent Column crossAxisAlignment.start) shrinks to its content, so spaceBetween does nothing and the right button moves left (TA1 landing card 2026-12-06: Scrutiny Check x 224 -> 144 in a 380 replica). Fix: `SizedBox(width: double.infinity, child: Wrap(...))`.
- PageView `onPageChanged` fires for every page crossed by animateToPage.
- `ScaffoldMessenger` wrapper in build() is useless for `showAppMessage(stateContext)`; use a Builder context / key.

## Look / fonts / accessibility
- Font removal (`font: GoogleFonts.x(fontWeight: W)`) is a no-op only if inner GoogleFonts family+weight AND outer fontWeight equal the base style (title/headline/display = InterTight w600; body/label = Inter normal): GoogleFonts registers one family per weight, so `font.copyWith(fontWeight: other)` keeps the inner weight's glyphs (`override` in flutter_flow_theme.dart). Removed overrides inside FF `if (false)` dead blocks are fine.
- "No visual change" claims: check the hunk list ends before `build()`.
- Visual pass stacked on uncommitted work: ui-designer scripts leave pre-pass copies (`form.orig`, `sheet.orig`) in the session scratchpad -> diff callbacks/readOnly/enabled and font keys against them, not HEAD (MECO D 2026-12-06).
- Accent restyles: text gets `onAccent`, but `iconColor:` set to a theme colour (white) is often missed -> invisible on light event colours (MECO page-4 locked Next, 2026-12-06).
- Checkbox `onChanged: null` ignores activeColor (grey fill, theme tick).
- InkWell placed inside an opaque `AppCard`/Container fill (no Material between) paints its ripple on the Scaffold Material UNDER the fill -> no tap feedback. Use `Material(color) > InkWell > Ink(decoration)` like `_RegulationTile` (schedule `_DocMissingTile`, 2026-12-22).
- `Semantics(button: true, excludeSemantics: true)` around an InkWell DROPS the InkWell's tap action (verified with a replica: `hasAction(tap)` false, performAction tap does nothing) -> screen readers hear "button" but can't activate it. Needs `onTap:` on the Semantics. Seen in AppBackButton, `_RegulationTile`, schedule `_DocMissingTile`, `_NoticeTile` (2026-12-23).
- Highlight rules rewritten during restyles: compare who gets the highlight before vs after and get user OK (Race Results 2026-12-22: HEAD gold for every row, restyle top-3 only; approved 2026-12-23).

## Null-safety of organiser-filled data (2026-12-03)
- FF code forces optional `EventsRow` fields with `!` (banner, cover image, colours, late-fee date, QR) -> "Unexpected null value" when an organiser leaves one empty. Search ALL driver/scrutineer pages with a python regex `\.\s*(field)\s*!` (multi-line FF formatting splits `widget\n.x!`), skip s_o_m/admin. `eventUid` is the PK (safe).
- Same class in `EventCategoriesRow` fee fields (`entryFee!`, `lateEntryFee!`, `tyreFee!` in MECO page) and `containerXRow!` after `querySingleRow` (empty on error).

## Forms: locks, check-all, busy guards
- Lock reviews: a guard `if (locked) return;` in onChanged/onTap keeps the control looking enabled (checkbox, Switch, clear 'x'); acceptable but note it. JK forms gate with `_beginSave` then a manual `_saving = false` on early return before `try` (2026-11-30).
- Check-all reviews: compare fields set to true vs Checkbox `value: _model.X` vs keys in the scrutineer save map; JK `ballastValue` is a driver field, not a check item (2026-11-30).
- New UI actions that mutate a field (e.g. a Remove button) while a page save is awaiting: check whether the save handler re-reads that field after an `await` (JK page-2 Save & Next re-reads `psIdProofUrl` for app_users after the Firestore write). Guard with the page busy flag (`_model.isBusy`). Found by JK rep in UP1 step 3+4, 2026-12-23.

## Shared-component extraction ("no functional change")
- Compare per spot: picker args (incl. defaults like isVideo/includeBlurHash), storageFolderPath (null = Firebase users/{uid}/uploads), format check, exception path (caught vs escaping), messages, lock, Remove-while-busy. Busy guards added by the component can change edge outcomes (J2 Remove during upload, 2026-12-23).
- Prove write blocks untouched: `git diff HEAD | grep ^@@` and check no hunk falls inside a `.update(`/`.insert(` block (UP1 step 5, 2026-12-23).
- `Uri.pathSegments` are ALREADY decoded: a second `Uri.decodeComponent` throws `Invalid URL encoding` on a literal '%' (`%25` in the URL) -> build crash if done in build(). Seen in `appUploadFileName` (UP1 step 0, 2026-12-23; fixed the same day, comment at app_file_upload.dart ~775).

## Wrap-only / feedback passes (2026-12-09)
- Prove "wrap-only": `git diff -w -U0 A B -- lib | grep '^-'` then filter out bare `)`/wrapped-widget openers and old SnackBar styling lines; anything left is a real change.
- GlobalKey dupes: `grep -oE "AppShakeTarget\(\s*key: [_a-zA-Z.()]+"` per file | `uniq -d`; per-item keys (tyre lots) use an Expando keyed by the row object.
- Check AppShakeTarget's direct child is never Expanded/Flexible/Positioned/Spacer (`grep -A2 "AppShakeTarget("`).
- Reveal after `await showDialog` without mounted guard is OK: revealFirstProblem checks `ctx.mounted`, helpers read only model fields.

## Diff tricks (python scratch scripts)
- Strip `//` lines, then whitespace; extract `onPressed|onChanged|validator|onTap|if(` bodies with bracket matching; Counter-diff HEAD vs now.
- Write maps: extract every `.update(data:{...})` HEAD vs now, zip by order, diff per key (PG(8) 2026-11-29).
- Lock-a-form inventory: grep `TextFormField\(|FlutterFlowDropDown|RadioButton\(|Checkbox\(|IconButton\(|selectMedia|showDatePicker|onTap:|onPressed:|onChanged:`.
- Line endings: working files may be LF even when the brief says CRLF; compare `grep -c $'\r$'` on the file vs `git show HEAD:file` before calling it churn.

## Source-pin tests
- A NEGATIVE `contains('...exact indentation...')` passes whatever the formatting (vacuous). Use whitespace-tolerant RegExp and prove it matches `git show HEAD:<file>` (python) (MECO M14, 2026-12-05).
- Whitespace-free source pins must also strip `//` comments (regex `(?<![:/])//[^\n]*`): a comment between statements breaks a contiguous pin (2026-12-22).
- Route-target pins via `XWidget.routeName` regex: a page's own `static routeName` declaration doesn't match (HI1, 2026-12-13).
- Late fixes landing mid-review often leave squashed-source pins stale (`app_file_upload_presets_test.dart` `_callArgs` pins): always rerun the full suite after the coordinator reports a change.
