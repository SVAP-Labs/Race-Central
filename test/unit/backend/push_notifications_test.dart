// Push notifications, app side (N1, 2026-12-20): payload → screen, when to
// ask for permission, the register-device call, and the wiring that must stay.
// No Firebase: pure rules + source pins.

import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/push/push_notifications.dart';

String _read(String path) => File(path).readAsStringSync();

void main() {
  group('pushRouteFromData', () {
    test('race_day opens Race Day', () {
      expect(pushRouteFromData({'screen': 'race_day'}),
          const PushRoute(PushScreen.raceDay));
    });

    test('noticeboard needs event_id; event_name optional', () {
      expect(
        pushRouteFromData({
          'screen': 'noticeboard',
          'event_id': 'e1',
          'event_name': 'Winter Cup R2',
        }),
        const PushRoute(PushScreen.noticeboard,
            eventId: 'e1', eventName: 'Winter Cup R2'),
      );
      expect(
        pushRouteFromData({'screen': 'noticeboard', 'event_id': ' e1 '}),
        const PushRoute(PushScreen.noticeboard, eventId: 'e1'),
      );
      expect(pushRouteFromData({'screen': 'noticeboard'}), isNull);
      expect(
          pushRouteFromData({'screen': 'noticeboard', 'event_id': ''}), isNull);
    });

    test('unknown / missing / wrong-type screen opens nothing', () {
      expect(pushRouteFromData({}), isNull);
      expect(pushRouteFromData({'screen': 'results'}), isNull);
      expect(pushRouteFromData({'screen': 3}), isNull);
    });
  });

  group('permission', () {
    test('allowed = authorized or provisional', () {
      expect(pushAllowed(AuthorizationStatus.authorized), isTrue);
      expect(pushAllowed(AuthorizationStatus.provisional), isTrue);
      expect(pushAllowed(AuthorizationStatus.denied), isFalse);
      expect(pushAllowed(AuthorizationStatus.notDetermined), isFalse);
    });

    test('ask once, only while not allowed', () {
      expect(
          shouldAskForPush(AuthorizationStatus.notDetermined,
              askedBefore: false),
          isTrue);
      // Android reports denied before its first prompt.
      expect(shouldAskForPush(AuthorizationStatus.denied, askedBefore: false),
          isTrue);
      expect(shouldAskForPush(AuthorizationStatus.denied, askedBefore: true),
          isFalse);
      expect(
          shouldAskForPush(AuthorizationStatus.authorized, askedBefore: false),
          isFalse);
    });
  });

  test('register-device body: action, token, platform', () {
    expect(
      registerDeviceBody(register: true, token: 'tok', platform: 'Android'),
      {'action': 'register', 'token': 'tok', 'platform': 'Android'},
    );
    expect(
      registerDeviceBody(register: false, token: 'tok', platform: 'iOS'),
      {'action': 'unregister', 'token': 'tok', 'platform': 'iOS'},
    );
    expect(kRegisterDeviceFunction, 'register-device');
    expect(kFirebaseTokenHeader, 'x-firebase-token');
  });

  test('supported on Android; iOS only when kIosPushEnabled (web is a no-op)',
      () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    // iOS push off for the App Review resubmission (user 2026-12-21).
    expect(kIosPushEnabled, isFalse);
    for (final (platform, supported) in [
      (TargetPlatform.android, true),
      (TargetPlatform.iOS, kIosPushEnabled),
      (TargetPlatform.windows, false),
      (TargetPlatform.macOS, false),
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(pushSupported, supported, reason: '$platform');
    }
  });

  group('wiring (source pins)', () {
    test('sign-out and account delete remove the device token first', () {
      final manager =
          _read('lib/auth/firebase_auth/firebase_auth_manager.dart');
      expect(
        manager.indexOf('PushNotifications.unregister()'),
        allOf(isNonNegative,
            lessThan(manager.indexOf('FirebaseAuth.instance.signOut()'))),
      );
      final delete = _read('lib/auth/account_delete_flow.dart');
      expect(
        delete.indexOf('PushNotifications.unregister()'),
        allOf(isNonNegative,
            lessThan(delete.indexOf('authManager.deleteUser(context)'))),
      );
    });

    test('set-up runs from every driver start page, drivers only', () {
      for (final path in [
        'lib/pages/user_pages/user_home_page/user_home_page_widget.dart',
        'lib/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart',
        'lib/pages/user_pages/driver_home_page/driver_home_page_widget.dart',
      ]) {
        final src = _read(path);
        expect(src, contains('PushNotifications.setUpForDriver('),
            reason: path);
        expect(src, contains('role == UserRole.Driver'), reason: path);
      }
    });

    test('tokens go to Supabase, never Firestore', () {
      final src = _read('lib/backend/push/push_notifications.dart');
      expect(src, contains('functions.invoke('));
      expect(src, isNot(contains('cloud_firestore')));
      // The Edge Function checks the header it is sent.
      final fn = _read('supabase/functions/register-device/index.ts');
      expect(fn, contains('"x-firebase-token"'));
    });
  });
}
