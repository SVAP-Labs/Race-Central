---
name: navigation-routing
description: Route guards, role routing details, route-table test, navigation call-site quirks and web Back behaviour (flutter-dev)
metadata:
  type: project
---

Basics (routes in nav.dart, public routes, role routing in the splash) are in CLAUDE.md and
`.claude/docs/architecture.md` — not repeated here.

- 2026-11-27 Route guards (R1): `FFRoute(requireAuth:, allowedRoles:)` in nav.dart; role check is `RoleGate` + pure `isRoleAllowed` in `lib/flutter_flow/nav/role_guard.dart` (inside pageBuilder, not go_router redirect, because the role loads after redirect runs). Test hook: `debugRoleSourceOverride`.
- 2026-11-27 Pinned route table: `test/unit/flutter_flow/nav/nav_route_table_test.dart` (path → (requireAuth, allowedRoles)); any nav.dart route change breaks it by design — tell qa-reviewer.
- 2026-12-13 nav_route_table_test pins the route COUNT too (`routes.length`, 46 on 2026-12-23) — update both the map and the count when adding routes.
- 2026-11-27 `authenticatedUserStream` is a broadcast stream (no replay): read `currentUserDocument` first, then listen. A missing Firestore user doc emits nothing (fromSnapshot throws, error swallowed) — always add a timeout when waiting for it.
- 2026-11-27 Many navigations are split across lines (`XxxWidget\n.routeName`) — grep with -B1 for `^\s*\.routeName` too when finding call sites. No string-literal route navigation exists.
- 2026-11-27 (R6) Auth2EditProfile back arrow: Scrutineer → ScruitneerLanding, others → UserEventsListPage; `/user-events-list` is now Driver-only. Sporting has no UI path to Edit Profile (direct URL only → RoleGate → splash → SportingLanding).
- 2026-11-27 DriverNavBar is used by UserEventsListPage, UserHomePage and (since 2026-12-22) DriverHomePage. Legacy s_o_m/admin pages never navigate to profile/driver pages.
- 2026-11-29 (SH2/B2) Web browser BACK (go_router 12, optionURLReflectsImperativeAPIs) never completes a `push` future: never `await context.pushNamed` in a button handler to reload after. Use `HubFormLauncher` (with_a_drop_page/hub_form_launcher.dart) + a didUpdateWidget reload; mechanics pinned in test/unit/pages/scrutiny_hub_await_push_test.dart.
