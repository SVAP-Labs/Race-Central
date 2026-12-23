---
name: test-setup
description: How to write backend-free Flutter tests in Race Central - what can be pumped, fakes for router/auth, layout/keyboard test recipes, existing pinned test files
metadata:
  type: reference
---

**Why:** agents never call Supabase/Firebase; these recipes were verified by running them.
**How to apply:** reuse before inventing a new setup; check the file still exists.

## Running
- PowerShell: `$env:Path = "C:\Installation\flutter\bin;" + $env:Path`. Full `flutter test` ~1 min.
- Analyze counting: line-based `($o -split "`n" | Select-String "warning -").Count`; concurrent agent edits can cause transient counts - re-run.

## What can / can't be pumped
- Never pump `MyApp` (needs Firebase/Supabase/FFAppState).
- Importing lib files that import Firebase/Supabase is fine on the VM if no client is touched; rows can be built in memory (`XxxRow({...})`). Functions that early-return before `SupaFlow.client` are testable.
- `XxxTable().queryRows` throws SYNCHRONOUSLY in build (SupaFlow.client) -> pages with cached table futures can't be pumped (scrutiny hub, JK page, IAME). Wait for S2 seam.
- Pages calling `UserRoleSource.firestore()` (splash, Edit Profile) touch FirebaseAuth.instance -> need a source seam.
- Pumpable: ScruitneerLandingWidget (uid '' -> []), Login/Create/Forgot (plain MaterialApp, 1200x2400), WeighmentPrintSheetWidget, vehicle/kart forms with missing ids (message page). Set `GoogleFonts.config.allowRuntimeFetching=false` and filter GoogleFonts errors.
- Custom actions: helpers private; only `upDatePageStatesAction` pure.
- Account delete (A3): orchestration `deleteAccountWithReauth` in `lib/auth/account_delete.dart` takes closures -> fake-testable; dialogs in `account_delete_flow.dart` pumpable; `runAccountDeleteFlow` itself touches authManager (not pumpable).

- `FlutterFlowTheme.of(context)` works in a plain MaterialApp (no setup). `Image.network` in flutter_test gets HTTP 400 -> errorBuilder runs after `tester.runAsync(() => Future.delayed(200ms))` + `pump()` (event_cover_image_test.dart, 2026-12-03).

## Router / auth fakes
- `createRouter(AppStateNotifier.instance)` builds if never mounted; call `route.redirect!` / `route.pageBuilder!` with a hand-made `GoRouterState`. Mounted mechanics: own `FFRoute(...).toRoute(notifier)` list with dummy builders. `FakeAuthUser extends BaseAuthUser`; role via `debugRoleSourceOverride`.
- Nav bar tests: dummy GoRoutes under real names/paths, check `routerDelegate.currentConfiguration.matches`.
- Web browser back: simulate via SystemChannels.navigation 'pushRouteInformation' with the recorded entry (scrutiny_hub_await_push_test.dart).
- Broadcast-stream events arrive after the frame of `pump()`: pump twice.

- Entry-point buttons that call `context.pushNamed(X.routeName)`: `MaterialApp.router` + own `GoRouter` with a dummy GoRoute under the real name/path, tap, `pumpAndSettle`, find the dummy text (race_history_qa_test.dart, 2026-12-13). Text scale via `MediaQuery.copyWith(textScaler: TextScaler.linear(s))` inside the route builder.
- Line endings: working files may be LF even when the brief says CRLF; compare `grep -c $'\r$'` on the file vs `git show HEAD:file` before calling it churn.

## Layout / keyboard
- `tester.view.physicalSize`, `devicePixelRatio = 1`, `addTearDown(tester.view.reset)`; insets via `MediaQuery.copyWith`; `tester.takeException()` isNull = no overflow.
- Keyboard: `tester.showKeyboard(field)` + `tester.view.viewInsets = FakeViewPadding(bottom: k)`; submit actions via `testTextInput.receiveAction`. Find FF fields by `decoration.labelText`. Check phone landscape 800x360 kbd 180.
- Ahem font ~1 em/glyph: measured heights are upper bounds.

## Pinned behaviour files (update deliberately)
- `nav_route_table_test.dart` (requireAuth/allowedRoles per path, route count).
- custom_functions `// BUG?:` pins (getEntryNumbers, formatRacePosition, isUrlPDF(null), weightStatus 9000, calculateAge future dob).
- Serialization: empty list -> null; bool only `== 'true'`; DateTime ms + UTC flag.
- Rows from maps: `AppUsersRow({'dob': '2011-11-30', 'age': 14})` (import backend/supabase/database/database.dart) - getters deserialize like prod.
- Form helpers: driver_scrutiny_helpers (age/U15, 2W gear map, result data), iame_form_helpers/lock, registration_form_helpers (JK), vehicle_scrutiny_helpers + kart_scrutiny_helpers (written data maps, route params), hub_form_launcher, weighment sheet.

## Entry-form frame replicas (2026-12-05)
- `test/unit/pages/meco_form_layout_test.dart` replicates the IAME/MECO frame (banner 0.1h + Expanded(Padding 40 > Column[StepProgressHeader, Expanded PageView])). Keyboard case: `tester.view.viewInsets = FakeViewPadding(bottom: N)`; Scaffold shrinks the body but `MediaQuery.sizeOf(...).height * 0.1` still uses the full height. 320x568 and 360x640+280 keyboard fit.

## Tyre lots (TA1, 2026-12-06)
- `TyreLotsStore` (ChangeNotifier) is the seam: subclass it, override `load()`/`createLot()`, inject via `TyreLotsPageModel()..store = fake` wrapped in `Provider<TyreLotsPageModel>.value` -> page pumpable (tyre_lots_page_test.dart). Camera dialog (mobile_scanner) not pumped.
- `DriverTyresSheet(loader: ...)` has a loader seam. Rollback/paging in `tyre_lots_data.dart` call SupaFlow directly: untestable until S2.

## Motion (2026-12-08)
- `AppSkeletonList` shimmer repeats forever: `pumpAndSettle` times out while it is on screen; pump fixed durations or replace it first.
- flutter_animate `delay:` (listEntrance stagger, up to 210 ms) is a `Future.delayed` timer: pump past it or the test fails with a pending timer. Disable all via `MediaQueryData(disableAnimations: true)` (reduceMotion).
- Animate replays only when its element is new (didUpdateWidget replays only on controller/duration/target change). Eager lists (shrinkWrap ListView in a SingleChildScrollView) never recycle -> no replay on scroll; lazy lists would replay.
- Listener pointer-up still reaches a Listener removed mid-press (hit-test path recorded at down) -> FFButton `_pressed` can't get stuck (verified with a temp test).

## Uploads (UP1, 2026-12-23)
- `AppFileUpload` seams: `picker:` (`AppFilePicker` fake returning SelectedFile/null), `UploadTarget` fake with a Completer (inline progress observable), `debugAppUploadNetworkImageBuilder` (no CachedNetworkImage in tests; reset in tearDown). Styled messages are 5 s SnackBars: pump 6 s at test end. `DeviceFilePicker` itself is not unit-testable (plugins): review its arg mapping by reading.
- Preset source pins in `app_file_upload_presets_test.dart` (squashed-source `_callArgs`); replace a spot's pin when it switches.

## Nested scroll (2026-12-22)
- Verified with a replica: vertical `PageView` (pdfx `PdfView`) inside the AppPage `SingleChildScrollView`: a drag inside the PDF pages the PDF (outer stays), a drag elsewhere scrolls the page; at the PDF's last page the drag is NOT passed to the outer scroll (no chaining; same as the FF original).
- Event info pages on AppPage (schedule, race results, regulations, streaming, track info) are pumpable with a null/blank id (no query built): `event_info_pages_restyle_qa_test.dart`.
- Late-upload probes (2026-12-23): host State with `_showBlock` toggle = block disposed while form alive; `pumpWidget(SizedBox)` = whole form gone. `completer.completeError` exercises the `threw` path (no parent call). Remove during upload: tap is a no-op via block `_working`.
