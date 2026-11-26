// Tests for lib/flutter_flow/nav/role_guard.dart (task R1, tests T1c).
//
// The role source is always faked (no Firebase): RoleGate gets an explicit
// UserRoleSource backed by a StreamController.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/flutter_flow/nav/role_guard.dart';

/// Mutable fake of the Firestore user document.
class FakeRoleSource {
  bool loaded = false;
  UserRole? role;
  final controller = StreamController<Object?>.broadcast();

  UserRoleSource get source => UserRoleSource(
        isLoaded: () => loaded,
        currentRole: () => role,
        changes: controller.stream,
      );

  /// Simulates the user document arriving / changing.
  void emit({required UserRole? role}) {
    loaded = true;
    this.role = role;
    controller.add(Object());
  }
}

const _loadingKey = Key('loading');
const _childKey = Key('child');

void main() {
  group('isRoleAllowed', () {
    test('null allowed set means any logged-in user, incl. no role', () {
      expect(isRoleAllowed(null, null), isTrue);
      for (final role in UserRole.values) {
        expect(isRoleAllowed(null, role), isTrue, reason: role.name);
      }
    });

    test('null role is never allowed on a restricted route', () {
      expect(isRoleAllowed({UserRole.Driver}, null), isFalse);
      expect(isRoleAllowed({UserRole.Scruitneer}, null), isFalse);
      expect(isRoleAllowed({UserRole.Sporting}, null), isFalse);
      expect(isRoleAllowed(UserRole.values.toSet(), null), isFalse);
    });

    // role x allowed-set table.
    const table = <UserRole, Map<UserRole, bool>>{
      UserRole.Driver: {
        UserRole.Driver: true,
        UserRole.Scruitneer: false,
        UserRole.Sporting: false,
      },
      UserRole.Scruitneer: {
        UserRole.Driver: false,
        UserRole.Scruitneer: true,
        UserRole.Sporting: false,
      },
      UserRole.Sporting: {
        UserRole.Driver: false,
        UserRole.Scruitneer: false,
        UserRole.Sporting: true,
      },
    };
    table.forEach((role, expectations) {
      expectations.forEach((allowed, expected) {
        test('${role.name} on {${allowed.name}} -> $expected', () {
          expect(isRoleAllowed({allowed}, role), expected);
        });
      });
    });

    test('empty allowed set denies everyone', () {
      for (final role in UserRole.values) {
        expect(isRoleAllowed(<UserRole>{}, role), isFalse);
      }
    });

    test('multi-role set allows each member', () {
      final set = {UserRole.Driver, UserRole.Scruitneer};
      expect(isRoleAllowed(set, UserRole.Driver), isTrue);
      expect(isRoleAllowed(set, UserRole.Scruitneer), isTrue);
      expect(isRoleAllowed(set, UserRole.Sporting), isFalse);
    });
  });

  group('RoleGate', () {
    late FakeRoleSource fake;
    late int deniedCalls;
    late int childBuilds;

    setUp(() {
      fake = FakeRoleSource();
      deniedCalls = 0;
      childBuilds = 0;
    });

    tearDown(() => fake.controller.close());

    Widget gate({
      Set<UserRole>? allowed = const {UserRole.Driver},
      Duration timeout = kRoleGateLoadTimeout,
    }) =>
        MaterialApp(
          home: RoleGate(
            allowedRoles: allowed,
            source: fake.source,
            timeout: timeout,
            onDenied: (_) => deniedCalls++,
            loading: const SizedBox(key: _loadingKey),
            child: Builder(builder: (_) {
              childBuilds++;
              return const SizedBox(key: _childKey);
            }),
          ),
        );

    testWidgets('loaded + allowed: child on the first frame', (tester) async {
      fake
        ..loaded = true
        ..role = UserRole.Driver;
      await tester.pumpWidget(gate());
      expect(find.byKey(_childKey), findsOneWidget);
      expect(find.byKey(_loadingKey), findsNothing);
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(deniedCalls, 0);
      expect(fake.controller.hasListener, isFalse,
          reason: 'no subscription needed when already loaded');
    });

    testWidgets('loaded + denied: onDenied once, child never built',
        (tester) async {
      fake
        ..loaded = true
        ..role = UserRole.Scruitneer;
      await tester.pumpWidget(gate());
      // onDenied runs post-frame, so it has fired after the first pump.
      expect(deniedCalls, 1);
      expect(find.byKey(_loadingKey), findsOneWidget);
      await tester.pump();
      fake.emit(role: UserRole.Scruitneer);
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(deniedCalls, 1);
      expect(childBuilds, 0);
    });

    testWidgets('loaded with null role on restricted route: denied',
        (tester) async {
      fake
        ..loaded = true
        ..role = null;
      await tester.pumpWidget(gate());
      expect(deniedCalls, 1);
      expect(childBuilds, 0);
    });

    testWidgets('null allowedRoles: child immediately even when not loaded',
        (tester) async {
      await tester.pumpWidget(gate(allowed: null));
      expect(find.byKey(_childKey), findsOneWidget);
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(deniedCalls, 0);
      expect(fake.controller.hasListener, isFalse);
    });

    testWidgets('loading -> allowed via stream', (tester) async {
      await tester.pumpWidget(gate());
      expect(find.byKey(_loadingKey), findsOneWidget);
      expect(childBuilds, 0);

      // An emission while still unloaded (e.g. null doc) keeps waiting.
      fake.controller.add(null);
      await tester.pump();
      expect(find.byKey(_loadingKey), findsOneWidget);

      fake.emit(role: UserRole.Driver);
      // Stream events arrive as microtasks after the frame of the first pump;
      // the rebuild happens on the next frame.
      await tester.pump();
      await tester.pump();
      expect(find.byKey(_childKey), findsOneWidget);
      expect(deniedCalls, 0);
      expect(fake.controller.hasListener, isFalse,
          reason: 'subscription cancelled once decided');
      // Timer was cancelled: nothing happens at the timeout.
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(deniedCalls, 0);
      expect(find.byKey(_childKey), findsOneWidget);
    });

    testWidgets('loading -> denied via stream', (tester) async {
      await tester.pumpWidget(gate());
      fake.emit(role: UserRole.Scruitneer);
      await tester.pump();
      await tester.pump();
      expect(deniedCalls, 1);
      expect(find.byKey(_loadingKey), findsOneWidget);
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(deniedCalls, 1);
      expect(childBuilds, 0);
    });

    testWidgets('timeout with no user document -> denied', (tester) async {
      await tester.pumpWidget(gate());
      await tester.pump(kRoleGateLoadTimeout - const Duration(milliseconds: 1));
      expect(deniedCalls, 0);
      expect(find.byKey(_loadingKey), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(); // post-frame callback
      expect(deniedCalls, 1);
      expect(childBuilds, 0);
      expect(fake.controller.hasListener, isFalse);
    });

    testWidgets('custom timeout is honoured', (tester) async {
      await tester.pumpWidget(gate(timeout: const Duration(seconds: 1)));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(deniedCalls, 1);
    });

    testWidgets(
        'timeout when doc loaded without a stream event: decides on real role',
        (tester) async {
      await tester.pumpWidget(gate());
      fake
        ..loaded = true
        ..role = UserRole.Driver; // no emit
      await tester.pump(kRoleGateLoadTimeout);
      await tester.pump();
      expect(find.byKey(_childKey), findsOneWidget);
      expect(deniedCalls, 0);
    });

    testWidgets('allowed decision is final: later role change keeps child',
        (tester) async {
      fake
        ..loaded = true
        ..role = UserRole.Driver;
      await tester.pumpWidget(gate());
      expect(find.byKey(_childKey), findsOneWidget);

      fake.emit(role: UserRole.Scruitneer);
      await tester.pump();
      fake.emit(role: null);
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(find.byKey(_childKey), findsOneWidget);
      expect(deniedCalls, 0);
    });

    testWidgets('disposed while loading: no errors, no onDenied',
        (tester) async {
      await tester.pumpWidget(gate());
      expect(fake.controller.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox());
      expect(fake.controller.hasListener, isFalse,
          reason: 'subscription cancelled in dispose');

      fake.emit(role: UserRole.Scruitneer);
      await tester.pump(kRoleGateLoadTimeout * 2);
      expect(deniedCalls, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('disposed between denial and post-frame: onDenied not called',
        (tester) async {
      await tester.pumpWidget(gate());
      // Deny and replace the tree in the same frame.
      fake.emit(role: UserRole.Scruitneer);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(deniedCalls, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('source falls back to debugRoleSourceOverride', (tester) async {
      fake
        ..loaded = true
        ..role = UserRole.Scruitneer;
      debugRoleSourceOverride = fake.source;
      addTearDown(() => debugRoleSourceOverride = null);
      await tester.pumpWidget(MaterialApp(
        home: RoleGate(
          allowedRoles: const {UserRole.Scruitneer},
          loading: const SizedBox(key: _loadingKey),
          child: const SizedBox(key: _childKey),
        ),
      ));
      expect(find.byKey(_childKey), findsOneWidget);
    });
  });
}
