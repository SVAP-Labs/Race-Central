---
name: test-setup
description: How to write backend-free Flutter tests in Race Central - running/counting, what can be pumped, fakes and seams (router, auth, uploads, tyre lots), layout/keyboard/motion recipes, pinned test files
metadata:
  type: reference
---

Recipes verified by running them. Who tests what: `.claude/docs/testing.md`.
**Why:** agents never call Supabase/Firebase, so every test needs a seam or a pumpable widget.
**How to apply:** reuse before inventing a new setup; check the file still exists.

## Running
- PowerShell: `$env:Path = "C:\Installation\flutter\bin;" + $env:Path`. Full `flutter test` ~1 min.
- Run ONE `flutter test` at a time (parallel processes clash in `build/test_cache`).
- Analyze counting: line-based `($o -split "`n" | Select-String "warning -").Count`, or count `^ *error -` / `^ *warning -`; bash `grep -c` on a PowerShell Out-File gave a wrong count once. Concurrent agent edits can cause transient counts - re-run.
- Scratchpad dir may not exist: mkdir before redirecting output. Scratchpad t.txt/an.txt may hold stale runs — check counts.
- Quick dart checks: `dart run <scratch>.dart`.
- Test layout: `test/unit/<mirror of lib path>_test.dart`; placeholder `test/widget_test.dart` kept. No `integration_test/` folder yet (2026-12-23).

## What can / can't be pumped
- Never pump `MyApp` (needs Firebase/Supabase/FFAppState).
- Importing lib files that import Firebase/Supabase is fine on the VM if no client is touched; rows can be built in memory (`XxxRow({...})`). Functions that early-return before `SupaFlow.client` are testable.
- Rows from maps: `AppUsersRow({'dob': '2011-11-30', 'age': 14})` (import backend/supabase/database/database.dart) - getters deserialize like prod.
- `XxxTable().queryRows` throws SYNCHRONOUSLY in build (SupaFlow.client) -> pages with cached table futures can't be pumped (scrutiny hub, JK page, IAME). Wait for S2 seam.
- Pages calling `UserRoleSource.firestore()` (splash, Edit Profile) touch FirebaseAuth.instance -> need a source seam.
- Pumpable: ScruitneerLandingWidget (uid '' -> []), Login/Create/Forgot (plain MaterialApp, 1200x2400), WeighmentPrintSheetWidget, vehicle/kart forms with missing ids (message page), event info pages on AppPage (schedule, race results, regulations, streaming, track info, past event) with a null/blank id (no query built). Set `GoogleFonts.config.allowRuntimeFetching=false` and filter GoogleFonts errors.
- `FlutterFlowTheme.of(context)` works in a plain MaterialApp (no setup). `Image.network` in flutter_test gets HTTP 400 -> errorBuilder runs after `tester.runAsync(() => Future.delayed(200ms))` + `pump()` (event_cover_image_test.dart, 2026-12-03).
- Custom actions: helpers private; only `upDatePageStatesAction` pure.

## Seams / fakes
- Account delete (A3): orchestration `deleteAccountWithReauth` in `lib/auth/account_delete.dart` takes closures -> fake-testable; dialogs in `account_delete_flow.dart` pumpable; `runAccountDeleteFlow` itself touches authManager (not pumpable).
- `RaceHistoryLoader` (`driver_race_history.dart`): fake with closures.
- Tyre lots (TA1): `TyreLotsStore` (ChangeNotifier) is the seam: subclass it, override `load()`/`createLot()`, inject via `TyreLotsPageModel()..store = fake` wrapped in `Provider<TyreLotsPageModel>.value` -> page pumpable (tyre_lots_page_test.dart). Camera dialog (mobile_scanner) not pumped. `DriverTyresSheet(loader: ...)` has a loader seam. Rollback/paging in `tyre_lots_data.dart` call SupaFlow directly: untestable until S2.
- Uploads (UP1): `AppFileUpload` seams: `picker:` (`AppFilePicker` fake returning SelectedFile/null), `UploadTarget` fake with a Completer (inline progress observable), `debugAppUploadNetworkImageBuilder` (no CachedNetworkImage in tests; reset in tearDown). Styled messages are 5 s SnackBars: pump 6 s at test end. `DeviceFilePicker` itself is not unit-testable (plugins): review its arg mapping by reading.
- Late-upload probes: host State with `_showBlock` toggle = block disposed while form alive; `pumpWidget(SizedBox)` = whole form gone. `completer.completeError` exercises the `threw` path (no parent call). Remove during upload: tap is a no-op via block `_working`.
- Screen-mount upload probes to copy for the next switch (S1): `profile_photo_upload_layout_qa_test.dart` (320/2x, web, cancel, upload, no Remove), `jk_upload_layout_qa_test.dart` (locked, null proof, source sheet), `iame_upload_layout_qa_test.dart`.

## Router / auth fakes
- `createRouter(AppStateNotifier.instance)` builds if never mounted; call `route.redirect!` / `route.pageBuilder!` with a hand-made `GoRouterState`. Mounted mechanics: own `FFRoute(...).toRoute(notifier)` list with dummy builders. `FakeAuthUser extends BaseAuthUser`; role via `debugRoleSourceOverride`.
- Nav bar tests: dummy GoRoutes under real names/paths, check `routerDelegate.currentConfiguration.matches`.
- Entry-point buttons that call `context.pushNamed(X.routeName)`: `MaterialApp.router` + own `GoRouter` with a dummy GoRoute under the real name/path, tap, `pumpAndSettle`, find the dummy text (race_history_qa_test.dart, 2026-12-13). Text scale via `MediaQuery.copyWith(textScaler: TextScaler.linear(s))` inside the route builder.
- Web browser back: simulate via SystemChannels.navigation 'pushRouteInformation' with the recorded entry (scrutiny_hub_await_push_test.dart).
- Broadcast-stream events arrive after the frame of `pump()`: pump twice.

## Layout / keyboard
- `tester.view.physicalSize`, `devicePixelRatio = 1`, `addTearDown(tester.view.reset)`; insets via `MediaQuery.copyWith`; `tester.takeException()` isNull = no overflow.
- Keyboard: `tester.showKeyboard(field)` + `tester.view.viewInsets = FakeViewPadding(bottom: k)`; submit actions via `testTextInput.receiveAction`. Find FF fields by `decoration.labelText`. Check phone landscape 800x360 kbd 180.
- Scaffold shrinks the body under a keyboard but `MediaQuery.sizeOf(...).height * 0.1` still uses the full height.
- Entry-form frame replica: `test/unit/pages/meco_form_layout_test.dart` replicates the IAME/MECO frame (banner 0.1h + Expanded(Padding 40 > Column[StepProgressHeader, Expanded PageView])); 320x568 and 360x640+280 keyboard fit (2026-12-05).
- Nested scroll (replica, 2026-12-22): vertical `PageView` (pdfx `PdfView`) inside the AppPage `SingleChildScrollView`: a drag inside the PDF pages the PDF (outer stays), a drag elsewhere scrolls the page; at the PDF's last page the drag is NOT passed to the outer scroll (no chaining; same as the FF original).
- Ahem font ~1 em/glyph: measured heights are upper bounds.

## Motion (2026-12-08)
- `AppSkeletonList` shimmer repeats forever: `pumpAndSettle` times out while it is on screen; pump fixed durations or replace it first.
- flutter_animate `delay:` (listEntrance stagger, up to 210 ms) is a `Future.delayed` timer: pump past it or the test fails with a pending timer. Disable all via `MediaQueryData(disableAnimations: true)` (reduceMotion).
- Animate replays only when its element is new (didUpdateWidget replays only on controller/duration/target change). Eager lists (shrinkWrap ListView in a SingleChildScrollView) never recycle -> no replay on scroll; lazy lists would replay.
- Listener pointer-up still reaches a Listener removed mid-press (hit-test path recorded at down) -> FFButton `_pressed` can't get stuck (verified with a temp test).

## Pinned behaviour files (update deliberately)
- `nav_route_table_test.dart` (requireAuth/allowedRoles per path, route count).
- custom_functions `// BUG?:` pins (getEntryNumbers, formatRacePosition, isUrlPDF(null), weightStatus 9000, calculateAge future dob).
- Serialization: empty list -> null; bool only `== 'true'`; DateTime ms + UTC flag.
- Form helpers: driver_scrutiny_helpers (age/U15, 2W gear map, result data), iame_form_helpers/lock, registration_form_helpers (JK), vehicle_scrutiny_helpers + kart_scrutiny_helpers (written data maps, route params), hub_form_launcher, weighment sheet.
- Upload spots: `app_file_upload_presets_test.dart` (squashed-source `_callArgs`; replace a spot's pin when it switches), `profile_photo_save_test.dart` (save/role), `jk_upload_spots_test.dart`, `iame_upload_spot_test.dart`.
- Restyled info pages (behaviour pins checked vs HEAD): `track_info_qa_test.dart` (whitespace-free source pins + null/blank-id pump), `event_info_pages_restyle_qa_test.dart`, `notice_entry_restyle_qa_test.dart`, `live_timing_restyle_qa_test.dart` (incl. AppPage.fill layout probes: 2x text, keyboard, landscape).
- `race_history_qa_test.dart` (query filters, allowed route targets, PastRacesLink compact, PastEventPage no-id pumpable).
