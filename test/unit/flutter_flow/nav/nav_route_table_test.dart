// Route table for R1 (requireAuth + allowedRoles per path), tests T1c.
//
// Builds the real router with createRouter() but never mounts it: each
// GoRoute's redirect / pageBuilder is called directly, so page widgets are
// only constructed (no initState, no Firebase/Supabase calls).
//
// requireAuth is observed through redirect (logged-out user -> '/Login');
// allowedRoles through pageBuilder (child is a RoleGate with that set).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/auth/base_auth_user_provider.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/flutter_flow/nav/nav.dart';
import 'package:race_central/flutter_flow/nav/role_guard.dart';
import 'package:race_central/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart';

class FakeAuthUser extends BaseAuthUser {
  FakeAuthUser({required this.loggedIn, this.uidValue});

  @override
  final bool loggedIn;
  final String? uidValue;

  @override
  bool get emailVerified => true;
  @override
  AuthUserInfo get authUserInfo => AuthUserInfo(uid: uidValue);
  @override
  Future? delete() => null;
  @override
  Future? updateEmail(String email) => null;
  @override
  Future? updatePassword(String newPassword) => null;
  @override
  Future? sendEmailVerification() => null;
}

const _driver = {UserRole.Driver};
const _scrut = {UserRole.Scruitneer};
const _sporting = {UserRole.Sporting};

/// path -> (requireAuth, allowedRoles). Expected table from the R1 brief,
/// independently checked against call sites.
const Map<String, (bool, Set<UserRole>?)> expectedTable = {
  // Public (decision D1).
  '/': (false, null),
  '/create-account': (false, null),
  '/Login': (false, null),
  '/forgot-password': (false, null),
  '/termsandconditions': (false, null),
  // Guest mode (App Review 5.1.1(v), 2026-12-20): "Skip" on the login screen.
  '/guest-events': (false, null),
  // Any logged-in user.
  '/landingSplashScreen': (true, null),
  '/create-profile': (true, null),
  '/profile-page': (true, null),
  '/EditProfile': (true, null),
  '/user-profile-page': (true, null),
  // Driver only since R6 (Scrutineers go back to their landing page).
  '/user-events-list': (true, _driver),
  '/driver-scrutiny-check': (true, null),
  '/jk-driver-scrutiny-check': (true, null),
  '/twowheel-driver-scrutiny-check': (true, null),
  '/KartScrutinyCheck': (true, null),
  '/OpenWheelScrutinyCheck': (true, null),
  '/TouringVehicleScrutinyCheck': (true, null),
  '/TwoWheelerScrutinyCheck': (true, null),
  '/OneMake4WScrutinyCheck': (true, null),
  '/EntryList': (true, null),
  '/liveTimingView': (true, null),
  '/raceResults': (true, null),
  '/streamingPage': (true, null),
  '/schedule': (true, null),
  '/Regulations': (true, null),
  '/NoticeBoard': (true, null),
  '/trackdetails': (true, null),
  // Driver only.
  '/home-page': (true, _driver),
  // New driver Home (2026-12-21).
  '/driver-home': (true, _driver),
  '/iameRegistration': (true, _driver),
  '/jKRegistration': (true, _driver),
  '/mecoRegistration': (true, _driver),
  // Scrutineer only.
  '/scruitneerLandingPage': (true, _scrut),
  '/ScrutinySummary': (true, _scrut),
  '/sealing-search': (true, _scrut),
  '/kartingSealing': (true, _scrut),
  '/engineSealPage': (true, _scrut),
  '/sealSummaryPage': (true, _scrut),
  // TA1 tyre lots (2026-12-06).
  '/tyreLots': (true, _scrut),
  // HI1 race history (2026-12-13).
  '/notifications': (true, _driver),
  '/race-history': (true, _driver),
  '/past-event': (true, _driver),
  // Sporting (legacy).
  '/SportingLandingPage': (true, _sporting),
  '/sportingSOM': (true, _sporting),
  '/somApproved': (true, _sporting),
  '/seal-summary-overview': (true, _sporting),
};

GoRouterState _stateFor(GoRouter router, GoRoute route) => GoRouterState(
      router.configuration,
      uri: Uri.parse(route.path),
      matchedLocation: route.path,
      name: route.name,
      path: route.path,
      fullPath: route.path,
      pathParameters: const {},
      pageKey: ValueKey(route.path),
    );

void main() {
  final notifier = AppStateNotifier.instance;
  late GoRouter router;
  late List<GoRoute> routes;

  setUpAll(() {
    router = createRouter(notifier);
    routes = router.configuration.routes.cast<GoRoute>();
  });

  test('route paths are exactly the expected table (no route added/lost)', () {
    final paths = routes.map((r) => r.path).toList();
    expect(paths.toSet().length, paths.length, reason: 'duplicate paths');
    expect(paths.toSet(), expectedTable.keys.toSet());
  });

  test('every route has a unique name', () {
    final names = routes.map((r) => r.name).toList();
    expect(names.every((n) => n != null && n.isNotEmpty), isTrue);
    expect(names.toSet().length, names.length);
  });

  testWidgets('requireAuth per path: logged-out user is sent to /Login',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }));
    notifier.update(FakeAuthUser(loggedIn: false));
    for (final route in routes) {
      notifier.clearRedirectLocation();
      final result = route.redirect!(ctx, _stateFor(router, route));
      final expectAuth = expectedTable[route.path]!.$1;
      expect(result, expectAuth ? '/Login' : null, reason: route.path);
      if (expectAuth) {
        expect(notifier.hasRedirect(), isTrue,
            reason: '${route.path} remembers the requested page');
        expect(notifier.getRedirectLocation(), route.path);
      } else {
        expect(notifier.hasRedirect(), isFalse, reason: route.path);
      }
    }
    notifier.clearRedirectLocation();
  });

  testWidgets('logged-in user passes every redirect', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }));
    notifier.clearRedirectLocation();
    notifier.update(FakeAuthUser(loggedIn: true, uidValue: 'u1'));
    for (final route in routes) {
      expect(route.redirect!(ctx, _stateFor(router, route)), isNull,
          reason: route.path);
    }
  });

  testWidgets('allowedRoles per path: restricted pages wrapped in RoleGate',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    notifier.update(FakeAuthUser(loggedIn: true, uidValue: 'u1'));
    notifier.stopShowingSplashImage();
    expect(notifier.loading, isFalse);

    for (final route in routes) {
      final page = route.pageBuilder!(ctx, _stateFor(router, route));
      expect(page, isA<MaterialPage<dynamic>>(), reason: route.path);
      final child = (page as MaterialPage<dynamic>).child;
      final expectedRoles = expectedTable[route.path]!.$2;
      if (expectedRoles == null) {
        expect(child, isNot(isA<RoleGate>()), reason: route.path);
      } else {
        expect(child, isA<RoleGate>(), reason: route.path);
        expect((child as RoleGate).allowedRoles, expectedRoles,
            reason: route.path);
      }
    }
  });

  test('47 routes (N2 added /notifications; driver Home added /driver-home; W1 removed weight check; TA1 added /tyreLots; HI1 added /race-history + /past-event; guest mode added /guest-events)', () {
    expect(routes.length, 47);
    expect(routes.any((r) => r.path == '/weightCheck'), isFalse);
  });

  // R6: /user-events-list is Driver-only. The REAL GoRoute is mounted next to
  // a dummy '/'. For denied roles the page widget is only constructed, never
  // built (so no Supabase/Firebase). For Driver, the real route's RoleGate
  // config is reused with a dummy child.
  group('R6 /user-events-list on the real route', () {
    late StreamController<Object?> changes;

    setUp(() {
      changes = StreamController<Object?>.broadcast();
      notifier.clearRedirectLocation();
      notifier.updateNotifyOnAuthChange(true);
      notifier.update(FakeAuthUser(loggedIn: true, uidValue: 'u-r6'));
      notifier.stopShowingSplashImage();
    });

    tearDown(() {
      debugRoleSourceOverride = null;
      changes.close();
    });

    void useRole(UserRole? role) => debugRoleSourceOverride = UserRoleSource(
          isLoaded: () => true,
          currentRole: () => role,
          changes: changes.stream,
        );

    GoRoute eventsListRoute() =>
        routes.singleWhere((r) => r.path == '/user-events-list');

    for (final role in [UserRole.Scruitneer, UserRole.Sporting, null]) {
      testWidgets('${role?.name ?? 'no role'} is sent to /', (tester) async {
        useRole(role);
        final testRouter = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, __) => const Scaffold(body: Text('SPLASH')),
            ),
            eventsListRoute(),
          ],
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: testRouter));
        await tester.pumpAndSettle();

        testRouter.push('/user-events-list');
        await tester.pumpAndSettle();
        expect(testRouter.getCurrentLocation(), '/');
        expect(find.text('SPLASH'), findsOneWidget);
        expect(find.byType(UserEventsListPageWidget), findsNothing);
      });
    }

    testWidgets('Driver is allowed', (tester) async {
      useRole(UserRole.Driver);
      late BuildContext ctx;
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      })));
      final page = eventsListRoute()
          .pageBuilder!(ctx, _stateFor(router, eventsListRoute()));
      final gate = (page as MaterialPage<dynamic>).child as RoleGate;
      expect(gate.child, isA<UserEventsListPageWidget>());

      var denied = 0;
      await tester.pumpWidget(MaterialApp(
        home: RoleGate(
          allowedRoles: gate.allowedRoles,
          loading: const Text('LOADING'),
          onDenied: (_) => denied++,
          child: const Text('EVENTS'),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('EVENTS'), findsOneWidget);
      expect(denied, 0);
    });
  });
}
