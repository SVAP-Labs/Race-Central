---
name: features
description: Where feature code lives: event info pages, tyre lots, race history, custom functions, deleted weight check (flutter-dev)
metadata:
  type: project
---

Driver Home / events list: [[registration-forms]]. Uploads: [[upload-component]]. Scrutiny/weighment: [[scrutiny-forms]].

## Event info pages (PG 11)

- 2026-12-06 (PG 11) Event info pages share `function_pages/event_info_helpers.dart` (hasEventInfoId, valueOrDash, isUsableLink, texts, results gate `eventResultsPublished`, `entryListRows` approved+sorted, `launchEventInfoLink`, EventInfoLoading/MissingState/ErrorState). `lib/components/app_error_state.dart` = AppEmptyState + Retry.
- 2026-12-06 Page pattern (PG 11): future cached in initState only when the id is usable; `_buildAppBar()` extracted so `_statusScaffold(child)` (missing id / error+Retry) keeps the back arrow.
- 2026-12-06 `flutter_flow_youtube_player.dart` has public `youtubeVideoIdFromUrl` (watch/embed/youtu.be/live, http+https). `FlutterFlowPdfViewer` now catches download/open errors → message (`kPdfLoadFailedMessage`).
- 2026-12-06 SessionTile / TrackStat use `widget.icon!` — widget tests must pass an icon. Results race dropdown is keyed per category (FutureBuilder `ValueKey`) so its controller can be reset to null on category change.

## Tyre lots (TA1)

- 2026-12-06 (TA1) Tyre lots live in `lib/pages/scruitneer_pages/tyre_lots_page/`: pure rules `tyre_lots_helpers.dart` (tests test/unit/pages/tyre_lots_helpers_test.dart), Supabase + `TyreLotsStore` ChangeNotifier `tyre_lots_data.dart` (paged reads, 1000-row PostgREST cap), camera/gun `tyre_scan_dialog.dart` (mobile_scanner 7.5.0), shared cards `tyre_lot_widgets.dart`, tabs `tyre_lots_tabs.dart`. Route `/tyreLots` (Scruitneer). Driver sheet: `user_home_page/driver_tyres_sheet.dart` (loader seam for tests).
- 2026-12-06 (TA1 review) Scrutineer landing: Tyres button sits on its own line UNDER the original Weighment/Scrutiny Check Row (user choice; the Row is unchanged). Typed comp nos go through `normalizeCompNo`/`sameCompNo` ('07'→'7'). "Unassigned" = NULL or '' — DB guards use `.or(kTyreUnassignedCompNoFilter)` / `kTyreUnassignedDriverFilter`.

## Race history (HI1)

- 2026-12-13 (HI1) Race history: loader + pure rules in `lib/backend/supabase/driver_race_history.dart` (istToday, isPastEventEnd strict, historyRaceResults race_type finals/race_1..3, season = chship_year else end year, `RaceHistoryLoader<T>` keyed cache). Pages `lib/pages/user_pages/race_history/` (`/race-history`, `/past-event?registrationId=`; Driver only); Race Day links via `PastRacesLink`/`SeePastRacesButton` in race_history_widgets.dart. Tests: test/unit/backend/driver_race_history_test.dart, test/unit/pages/race_history_widgets_test.dart.

## Custom functions / removed code

- 2026-11-27 (W1) `lib/weight_check/` and `lib/components/driver_weight_row_*` deleted; `functions.weightStatus` is now unused (kept, tested).
- 2026-12-07 (B1) `isUrlPDF` = path-extension check (null-safe); `getEntryNumbers` deleted; `weightStatus` NaN → INVALID, limit 9000 kg.
