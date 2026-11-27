// Tests for the splash screen routing decision and waitForUserLoaded
// (page review PG, 2026-11-27). No Firebase: the user document is faked.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/flutter_flow/nav/role_guard.dart';
import 'package:race_central/pages/landing_splash_screen/landing_splash_screen_model.dart';

void main() {
  group('splashDestination (same order as before the refactor)', () {
    SplashDestination dest(UserRole? role,
            {bool dob = true, bool event = false}) =>
        splashDestination(
            role: role, hasDateOfBirth: dob, hasChosenEvent: event);

    test('Driver with DOB → last chosen event, else events list', () {
      expect(dest(UserRole.Driver, event: true),
          SplashDestination.driverEventHome);
      expect(dest(UserRole.Driver), SplashDestination.driverEventsList);
    });

    test('Driver without DOB → create profile', () {
      expect(dest(UserRole.Driver, dob: false, event: true),
          SplashDestination.createProfile);
    });

    test('Scrutineer and Sporting → own home, with or without DOB', () {
      for (final dob in [true, false]) {
        expect(dest(UserRole.Scruitneer, dob: dob),
            SplashDestination.scrutineerHome);
        expect(
            dest(UserRole.Sporting, dob: dob), SplashDestination.sportingHome);
      }
    });

    test('no role → create account', () {
      expect(dest(null), SplashDestination.createAccount);
      expect(dest(null, dob: false), SplashDestination.createAccount);
    });

    test('Organiser roles (organiser web app only) → sign out', () {
      for (final role in [UserRole.Organiser, UserRole.Organiser_Office]) {
        expect(dest(role), SplashDestination.signOut);
        expect(dest(role, dob: false), SplashDestination.createProfile);
      }
    });
  });

  group('waitForUserLoaded', () {
    late bool loaded;
    late StreamController<Object?> changes;
    UserRoleSource source() => UserRoleSource(
          isLoaded: () => loaded,
          currentRole: () => null,
          changes: changes.stream,
        );

    setUp(() {
      loaded = false;
      changes = StreamController<Object?>.broadcast();
    });
    tearDown(() => changes.close());

    test('already loaded → true at once', () async {
      loaded = true;
      expect(await waitForUserLoaded(source()), isTrue);
    });

    test('loads later → true when the document arrives', () async {
      final result = waitForUserLoaded(source(),
          timeout: const Duration(seconds: 5));
      changes.add(null); // change without document yet: keeps waiting
      await Future<void>.delayed(Duration.zero);
      loaded = true;
      changes.add(Object());
      expect(await result, isTrue);
    });

    test('change event without a document does not complete early', () async {
      var done = false;
      final result = waitForUserLoaded(source(),
              timeout: const Duration(milliseconds: 200))
          .then((v) {
        done = true;
        return v;
      });
      changes.add(null);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(done, isFalse); // still waiting for the document
      loaded = true;
      changes.add(Object());
      expect(await result, isTrue);
      expect(changes.hasListener, isFalse); // subscription cleaned up
    });

    test('loaded without a change event → true at the timeout', () async {
      final result = waitForUserLoaded(source(),
          timeout: const Duration(milliseconds: 20));
      loaded = true; // e.g. maybeCreateUser set the document directly
      expect(await result, isTrue);
      expect(changes.hasListener, isFalse);
    });

    test('never loads → false after the timeout', () async {
      expect(
          await waitForUserLoaded(source(),
              timeout: const Duration(milliseconds: 20)),
          isFalse);
      expect(changes.hasListener, isFalse); // subscription cleaned up
    });
  });
}
