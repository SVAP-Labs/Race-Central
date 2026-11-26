// Router-level tests for the R1 guards (tests T1c): real go_router +
// FFRoute.toRoute + AppStateNotifier, with dummy page builders, a fake auth
// user and a fake role source (debugRoleSourceOverride). No Firebase/Supabase.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/auth/base_auth_user_provider.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/flutter_flow/nav/nav.dart';
import 'package:race_central/flutter_flow/nav/role_guard.dart';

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

class FakeRoleSource {
  bool loaded = false;
  UserRole? role;
  final controller = StreamController<Object?>.broadcast();

  UserRoleSource get source => UserRoleSource(
        isLoaded: () => loaded,
        currentRole: () => role,
        changes: controller.stream,
      );
}

Widget _label(String text) => Scaffold(body: Text(text));

/// Mirrors the shape of createRouter(): public '/', '/Login', '/terms';
/// '/any' needs auth only; '/driver' and '/scrut' are role-restricted.
GoRouter _buildRouter(AppStateNotifier n) => GoRouter(
      initialLocation: '/',
      refreshListenable: n,
      routes: [
        FFRoute(
          name: 'init',
          path: '/',
          builder: (_, __) => _label(n.loggedIn ? 'SPLASH' : 'LOGIN'),
        ),
        FFRoute(
          name: 'login',
          path: '/Login',
          builder: (_, __) => _label('LOGIN'),
        ),
        FFRoute(
          name: 'terms',
          path: '/terms',
          builder: (_, __) => _label('TERMS'),
        ),
        FFRoute(
          name: 'any',
          path: '/any',
          requireAuth: true,
          builder: (_, p) => _label('ANY ${p.getParam('x', ParamType.String)}'),
        ),
        FFRoute(
          name: 'driver',
          path: '/driver',
          requireAuth: true,
          allowedRoles: const {UserRole.Driver},
          builder: (_, __) => _label('DRIVER'),
        ),
        FFRoute(
          name: 'scrut',
          path: '/scrut',
          requireAuth: true,
          allowedRoles: const {UserRole.Scruitneer},
          builder: (_, __) => _label('SCRUT'),
        ),
      ].map((r) => r.toRoute(n)).toList(),
    );

void main() {
  final notifier = AppStateNotifier.instance;
  late FakeRoleSource roles;
  late GoRouter router;
  var uidCounter = 0;

  void logOut() => notifier.update(FakeAuthUser(loggedIn: false));
  void logIn() =>
      notifier.update(FakeAuthUser(loggedIn: true, uidValue: 'u${++uidCounter}'));

  Future<void> pumpApp(WidgetTester tester) async {
    router = _buildRouter(notifier);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  setUp(() {
    roles = FakeRoleSource();
    debugRoleSourceOverride = roles.source;
    notifier.clearRedirectLocation();
    notifier.updateNotifyOnAuthChange(true);
    notifier.stopShowingSplashImage();
    logOut();
  });

  tearDown(() {
    debugRoleSourceOverride = null;
    roles.controller.close();
    notifier.clearRedirectLocation();
  });

  String location() => router.getCurrentLocation();

  testWidgets('public routes are reachable logged out', (tester) async {
    await pumpApp(tester);
    expect(find.text('LOGIN'), findsOneWidget);
    router.go('/terms');
    await tester.pumpAndSettle();
    expect(find.text('TERMS'), findsOneWidget);
    router.go('/Login');
    await tester.pumpAndSettle();
    expect(find.text('LOGIN'), findsOneWidget);
    expect(notifier.hasRedirect(), isFalse);
  });

  testWidgets('logged out -> /Login, then back to the requested page',
      (tester) async {
    await pumpApp(tester);
    router.go('/any?x=42');
    await tester.pumpAndSettle();
    expect(location(), '/Login');
    expect(find.text('LOGIN'), findsOneWidget);
    expect(notifier.getRedirectLocation(), '/any?x=42');

    logIn(); // uid changes -> notifyListeners -> router refresh
    await tester.pumpAndSettle();
    expect(location(), '/any?x=42');
    expect(find.text('ANY 42'), findsOneWidget);
    expect(notifier.hasRedirect(), isFalse);
  });

  testWidgets('logged out on a role route -> /Login; login as allowed role',
      (tester) async {
    await pumpApp(tester);
    router.go('/scrut');
    await tester.pumpAndSettle();
    expect(location(), '/Login');

    roles
      ..loaded = true
      ..role = UserRole.Scruitneer;
    logIn();
    await tester.pumpAndSettle();
    expect(location(), '/scrut');
    expect(find.text('SCRUT'), findsOneWidget);
  });

  testWidgets('login as wrong role after deep link -> denied -> / (no loop)',
      (tester) async {
    await pumpApp(tester);
    router.go('/scrut');
    await tester.pumpAndSettle();
    roles
      ..loaded = true
      ..role = UserRole.Driver;
    logIn();
    await tester.pumpAndSettle();
    expect(location(), '/');
    expect(find.text('SPLASH'), findsOneWidget);
    expect(find.text('SCRUT'), findsNothing);
    expect(notifier.hasRedirect(), isFalse);
  });

  testWidgets('Driver on Scrutineer route -> / ; Driver route allowed',
      (tester) async {
    roles
      ..loaded = true
      ..role = UserRole.Driver;
    logIn();
    await pumpApp(tester);
    expect(find.text('SPLASH'), findsOneWidget);

    router.go('/driver');
    await tester.pumpAndSettle();
    expect(find.text('DRIVER'), findsOneWidget);

    router.push('/scrut');
    await tester.pumpAndSettle();
    expect(location(), '/');
    expect(find.text('SCRUT'), findsNothing);
    expect(find.text('SPLASH'), findsOneWidget);
  });

  testWidgets('Scrutineer: any-role route allowed, Driver route denied',
      (tester) async {
    roles
      ..loaded = true
      ..role = UserRole.Scruitneer;
    logIn();
    await pumpApp(tester);
    router.go('/any');
    await tester.pumpAndSettle();
    expect(find.text('ANY null'), findsOneWidget);
    router.go('/driver');
    await tester.pumpAndSettle();
    expect(location(), '/');
  });

  testWidgets('role still loading: loading view, then page when doc arrives',
      (tester) async {
    logIn();
    await pumpApp(tester);
    router.go('/scrut');
    await tester.pump();
    await tester.pump();
    expect(find.text('SCRUT'), findsNothing);
    expect(find.byType(Image), findsOneWidget, reason: 'route loading view');

    roles
      ..loaded = true
      ..role = UserRole.Scruitneer;
    roles.controller.add(Object());
    await tester.pumpAndSettle();
    expect(location(), '/scrut');
    expect(find.text('SCRUT'), findsOneWidget);
  });

  testWidgets('user doc never arrives: after timeout -> /', (tester) async {
    logIn();
    await pumpApp(tester);
    router.go('/scrut');
    await tester.pump();
    await tester.pump(kRoleGateLoadTimeout);
    await tester.pumpAndSettle();
    expect(location(), '/');
  });

  testWidgets('logout then login as another role: gate uses the new role',
      (tester) async {
    roles
      ..loaded = true
      ..role = UserRole.Driver;
    logIn();
    await pumpApp(tester);
    router.go('/driver');
    await tester.pumpAndSettle();
    expect(find.text('DRIVER'), findsOneWidget);

    // Logout: Firestore source clears the doc (currentUserDocument = null).
    roles
      ..loaded = false
      ..role = null;
    logOut();
    router.go('/Login');
    await tester.pumpAndSettle();

    roles
      ..loaded = true
      ..role = UserRole.Scruitneer;
    logIn();
    router.go('/driver');
    await tester.pumpAndSettle();
    expect(location(), '/');
    router.go('/scrut');
    await tester.pumpAndSettle();
    expect(find.text('SCRUT'), findsOneWidget);
  });
}
