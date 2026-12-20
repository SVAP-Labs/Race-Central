// Push notifications, app side (N1 phase 1, 2026-12-20).
//
// Drivers only (user decision 2026-12-20). The app asks for permission once,
// after a driver opens their home, registers the device token in Supabase
// (`device_tokens`, through the Edge Function `register-device`, which checks
// the Firebase login) and opens the right screen when a notification is
// tapped. Sending happens in Supabase (database triggers → Edge Function
// `send-push` → FCM), so organiser-app changes notify too.
//
// Android + iOS only; on web every call is a no-op (web push needs our own
// hosting — later).

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/supabase/supabase.dart';
import '/components/app_message.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';

// ---------------------------------------------------------------------------
// Pure rules (unit-tested)
// ---------------------------------------------------------------------------

/// Supabase Edge Function that stores / removes this device's token.
const kRegisterDeviceFunction = 'register-device';

/// Header carrying the Firebase ID token (the function verifies it and finds
/// the driver's `app_users` row by `firebase_uid`).
const kFirebaseTokenHeader = 'x-firebase-token';

/// SharedPreferences flag: the permission explanation was shown once.
const kPushPromptShownKey = 'push_prompt_shown_v1';

const kPushPromptTitle = 'Get race updates';
const kPushPromptMessage =
    'Race Central can notify you about new notices for your events, your '
    'entry approval and your scrutiny status.';
const kPushPromptAllowText = 'Allow';
const kPushPromptLaterText = 'Not now';

/// Screens a notification can open (`data.screen` from the server).
enum PushScreen { raceDay, noticeboard }

/// What a tapped notification opens.
@immutable
class PushRoute {
  const PushRoute(this.screen, {this.eventId, this.eventName});

  final PushScreen screen;
  final String? eventId;
  final String? eventName;

  @override
  bool operator ==(Object other) =>
      other is PushRoute &&
      other.screen == screen &&
      other.eventId == eventId &&
      other.eventName == eventName;

  @override
  int get hashCode => Object.hash(screen, eventId, eventName);

  @override
  String toString() => 'PushRoute($screen, $eventId, $eventName)';
}

/// Reads the notification's data payload: `screen` = `race_day` or
/// `noticeboard` (the latter needs `event_id`; `event_name` optional).
/// Unknown or incomplete payloads open nothing (null).
PushRoute? pushRouteFromData(Map<String, dynamic> data) {
  String? text(String key) {
    final value = data[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  switch (text('screen')) {
    case 'race_day':
      return const PushRoute(PushScreen.raceDay);
    case 'noticeboard':
      final eventId = text('event_id');
      if (eventId == null) {
        return null;
      }
      return PushRoute(
        PushScreen.noticeboard,
        eventId: eventId,
        eventName: text('event_name'),
      );
  }
  return null;
}

/// True when notifications may be shown (granted, or iOS provisional).
bool pushAllowed(AuthorizationStatus status) =>
    status == AuthorizationStatus.authorized ||
    status == AuthorizationStatus.provisional;

/// Show the explanation + system prompt only once, and only while not yet
/// allowed (Android reports `denied` before the first prompt).
bool shouldAskForPush(AuthorizationStatus status,
        {required bool askedBefore}) =>
    !askedBefore && !pushAllowed(status);

/// Body for [kRegisterDeviceFunction]: `register` (store / move this token to
/// the signed-in driver) or `unregister` (remove it).
Map<String, Object?> registerDeviceBody({
  required bool register,
  required String token,
  required String platform,
}) =>
    {
      'action': register ? 'register' : 'unregister',
      'token': token,
      'platform': platform,
    };

/// Only phones/tablets get notifications for now.
/// iOS push is OFF for the App Review resubmission (user 2026-12-21): the
/// Xcode capabilities (go-live step 7) and the privacy-policy update (step 8)
/// are not done yet. Turn it back on with [kIosPushEnabled] in the next
/// version, after steps 7-10 of docs/push-notifications-setup.md.
const bool kIosPushEnabled = false;

bool get pushSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        (kIosPushEnabled && defaultTargetPlatform == TargetPlatform.iOS));

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

class PushNotifications {
  PushNotifications._();

  static bool _started = false;
  static String? _token;
  static final _subscriptions = <StreamSubscription<Object?>>[];

  static String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'iOS' : 'Android';

  /// Calls [kRegisterDeviceFunction] with the Firebase ID token. True on
  /// success; never throws.
  static Future<bool> _callRegisterDevice(String token,
      {required bool register}) async {
    try {
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        return false;
      }
      final response = await SupaFlow.client.functions.invoke(
        kRegisterDeviceFunction,
        body: registerDeviceBody(
            register: register, token: token, platform: _platform),
        headers: {kFirebaseTokenHeader: idToken},
      );
      return response.status == 200;
    } catch (e) {
      debugPrint('Push: register-device ($register) failed: $e');
      return false;
    }
  }

  /// Called when a driver's home (Race Day or Events) opens. Runs once per
  /// app start; never throws and never blocks the page.
  static Future<void> setUpForDriver(BuildContext context) async {
    if (!pushSupported || _started) {
      return;
    }
    _started = true;
    try {
      final messaging = FirebaseMessaging.instance;
      _listen(messaging);

      var status =
          (await messaging.getNotificationSettings()).authorizationStatus;
      final prefs = await SharedPreferences.getInstance();
      final askedBefore = prefs.getBool(kPushPromptShownKey) ?? false;
      if (shouldAskForPush(status, askedBefore: askedBefore) &&
          context.mounted) {
        await prefs.setBool(kPushPromptShownKey, true);
        final allow = await _showExplanation(context);
        if (allow) {
          status = (await messaging.requestPermission()).authorizationStatus;
        }
      }

      if (pushAllowed(status)) {
        final token = await _getToken(messaging);
        if (token != null) {
          await _saveToken(token);
        }
        _subscriptions.add(messaging.onTokenRefresh.listen(
          _saveToken,
          onError: (Object e) => debugPrint('Push: token refresh error: $e'),
        ));
      }

      // App opened from a tapped notification while it was closed.
      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _open(initial);
      }
    } catch (e) {
      debugPrint('Push: set-up failed: $e');
    }
  }

  /// Removes this device's token for the signed-in user, so the next person
  /// to log in on this device doesn't get their notifications. Call before
  /// signing out (still authenticated). Never throws; gives up after 5 s.
  static Future<void> unregister() async {
    // Nothing was set up in this app run (or already removed): no token row.
    if (!pushSupported || !_started) {
      return;
    }
    try {
      await _unregister().timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('Push: unregister failed: $e');
    }
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _subscriptions.clear();
    _token = null;
    _started = false;
  }

  static Future<void> _unregister() async {
    final token = _token;
    if (token == null) {
      return;
    }
    await _callRegisterDevice(token, register: false);
    await FirebaseMessaging.instance.deleteToken();
  }

  static void _listen(FirebaseMessaging messaging) {
    // App open: the system shows nothing, so show our styled message.
    _subscriptions.add(FirebaseMessaging.onMessage.listen((message) {
      final context = appNavigatorKey.currentContext;
      final n = message.notification;
      if (context == null || n == null) {
        return;
      }
      final text = [n.title, n.body]
          .whereType<String>()
          .where((t) => t.trim().isNotEmpty)
          .join('\n');
      if (text.isNotEmpty) {
        showAppMessage(context, text, type: AppMessageType.info);
      }
    }));
    // App in the background: notification tapped.
    _subscriptions.add(FirebaseMessaging.onMessageOpenedApp.listen(_open));
  }

  /// iOS hands out a token only after APNs registered; retry briefly.
  static Future<String?> _getToken(FirebaseMessaging messaging) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        if (defaultTargetPlatform == TargetPlatform.iOS &&
            await messaging.getAPNSToken() == null) {
          await Future<void>.delayed(const Duration(seconds: 2));
          continue;
        }
        return await messaging.getToken();
      } catch (e) {
        debugPrint('Push: getToken attempt ${attempt + 1} failed: $e');
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    return null;
  }

  static Future<void> _saveToken(String token) async {
    if (await _callRegisterDevice(token, register: true)) {
      _token = token;
    }
  }

  static void _open(RemoteMessage message) {
    final route = pushRouteFromData(message.data);
    final context = appNavigatorKey.currentContext;
    if (route == null || context == null) {
      return;
    }
    switch (route.screen) {
      case PushScreen.raceDay:
        context.goNamed(
          UserHomePageWidget.routeName,
          queryParameters: {
            'eventUID': serializeParam(
              FFAppState().userChoosenEvent,
              ParamType.String,
            ),
          }.withoutNulls,
        );
      case PushScreen.noticeboard:
        context.pushNamed(
          NoticeBoardPageWidget.routeName,
          queryParameters: {
            'eventId': serializeParam(route.eventId, ParamType.String),
            'eventName': serializeParam(route.eventName, ParamType.String),
          }.withoutNulls,
        );
    }
  }

  static Future<bool> _showExplanation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = FlutterFlowTheme.of(dialogContext);
        return AlertDialog(
          backgroundColor: theme.secondaryBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
          icon: Icon(Icons.notifications_active_rounded,
              color: theme.tertiary, size: 32.0),
          title: Text(
            kPushPromptTitle,
            style: theme.titleMedium.override(letterSpacing: 0.0),
          ),
          content: Text(
            kPushPromptMessage,
            style: theme.bodyMedium.override(letterSpacing: 0.0),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                kPushPromptLaterText,
                style: theme.bodyMedium
                    .override(color: theme.secondaryText, letterSpacing: 0.0),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                kPushPromptAllowText,
                style: theme.titleSmall
                    .override(color: theme.tertiary, letterSpacing: 0.0),
              ),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}
