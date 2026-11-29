# flutter-dev memory
Short, dated facts. Correct or delete wrong entries.

- 2026-11-26 Role routing: `lib/pages/landing_splash_screen/landing_splash_screen_widget.dart` reads Firestore `currentUserDocument.role` (UserRole.Driver / Scruitneer / Sporting).
- 2026-11-26 All routes are declared in `lib/flutter_flow/nav/nav.dart` (`XxxWidget.routePath`).
- 2026-11-26 Startup order in `lib/main.dart`: initFirebase() → SupaFlow.initialize() → FFAppState.initializePersistedState().
- 2026-11-26 Colours/typography: `lib/flutter_flow/flutter_flow_theme.dart`.
- 2026-11-27 Route guards (R1): `FFRoute(requireAuth:, allowedRoles:)` in nav.dart; role check is `RoleGate` + pure `isRoleAllowed` in `lib/flutter_flow/nav/role_guard.dart` (inside pageBuilder, not go_router redirect, because the role loads after redirect runs). Test hook: `debugRoleSourceOverride`.
- 2026-11-27 Only public routes: '/', /Login, /create-account, /forgot-password, /termsandconditions. nav.dart has 41 FFRoutes (incl. '_initialize') after W1 removed /weightCheck.
- 2026-11-27 `authenticatedUserStream` is a broadcast stream (no replay): read `currentUserDocument` first, then listen. A missing Firestore user doc emits nothing (fromSnapshot throws, error swallowed) — always add a timeout when waiting for it.
- 2026-11-27 Scrutiny forms under `lib/pages/user_pages/0*_*` are shared: Drivers open them from user_home_page, Scrutineers from with_a_drop_page; they branch on `currentUserDocument?.role` internally.
- 2026-11-27 Many navigations are split across lines (`XxxWidget\n.routeName`) — grep with -B1 for `^\s*\.routeName` too when finding call sites. No string-literal route navigation exists.
- 2026-11-27 (R6) Auth2EditProfile back arrow: Scrutineer → ScruitneerLanding, others → UserEventsListPage; `/user-events-list` is now Driver-only. Sporting has no UI path to Edit Profile (direct URL only → RoleGate → splash → SportingLanding).
- 2026-11-27 Shared scrutiny forms (`user_pages/0*`): the post-submit `goNamed(UserEventsListPage)` sits in the non-Scrutineer branch (vehicle forms: `if role==Scruitneer {...} else {...}`; driver forms: inside `if role==Driver`). Scrutineers never hit it.
- 2026-11-27 DriverNavBar is only used by UserEventsListPage + UserHomePage. Legacy s_o_m/admin pages never navigate to profile/driver pages.
- 2026-11-27 (R7) `edit_profile_auth2_widget.dart` (component in Auth2CreateProfile) writes `currentUserDocument?.role ?? Driver` to both app_users.role (`.name`) and Firestore. Signup (`auth2_create_widget.dart`) still writes Driver; Auth2EditProfile page writes no role.
- 2026-11-27 (W1) `lib/weight_check/` and `lib/components/driver_weight_row_*` deleted; `functions.weightStatus` is now unused (kept, tested). `lib/components/` only has error_component + to_display_nothing.
- 2026-11-27 Auth pages don't get `UserRole` from `/backend/backend.dart`; import `/backend/schema/enums/enums.dart` explicitly.
- 2026-11-27 Pinned route table: `test/unit/flutter_flow/nav/nav_route_table_test.dart` (path → (requireAuth, allowedRoles)); any nav.dart route change breaks it by design — tell qa-reviewer.
- 2026-11-29 (IA1) IAME form view-only lock: `locked = iameFormLocked(row?.status)` (`iame_form_helpers.dart`) defined once after the row in the FutureBuilder of `iame_registration_widget.dart`; TextFormFields get `readOnly: locked` (never `enabled: false`, it greys text), clear-X `suffixIcon: !locked && ...`, dropdowns `disabled: locked`, radios `onChanged: locked ? null : ...`.
- 2026-11-29 Disabled Material Radio/Checkbox ignore `activeColor` (grey). Keep brand colours: Checkbox `fillColor` resolver; radios via `keepRadioColoursWhenLocked` (radioTheme fillColor, only when locked). FlutterFlowIconButton with null onPressed keeps its colours (icon has explicit colour).
- 2026-11-29 FlutterFlowDropDown shows blank/hint when controller value is not in `options` (`currentValue`). Number RPC `get_available_entry_numbers_string` can omit the driver's own saved number (rejected rows, list not loaded) → `iameLockedNumberOptions` adds it for display when locked.
- 2026-11-29 `iame_registration_widget.dart` is CRLF and NOT dart-formatted — don't run `dart format` on it (huge diff); scripted edits must keep `\r\n`.
