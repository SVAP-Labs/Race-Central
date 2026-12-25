// Push notifications, app side (N1 phase 1, 2026-12-20).
//
// Drivers only (user decision 2026-12-20). The app asks for permission once,
// after a driver opens their home. A driver who said no can turn it on later
// (user 2026-12-25): Profile row, reminder after submitting an entry, card on
// the Notice Board. The app registers the device token in Supabase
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
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '/backend/push/my_notifications.dart';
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

/// Reminder after submitting an entry, while notifications are off.
const kPushSubmitTitle = 'Know when your entry is approved?';
const kPushSubmitMessage =
    'Notifications are off. Turn them on and we will tell you when the '
    'organiser approves your entry.';
const kPushTurnOnText = 'Turn on';

/// Shown when the phone will not show its own permission box any more.
const kPushSettingsTitle = 'Turn on in phone settings';
const kPushSettingsMessage =
    'Your phone is blocking notifications from Race Central. Open settings, '
    'tap Notifications and allow them.';
const kPushSettingsOpenText = 'Open settings';

const kPushOnMessage = 'Notifications are on.';
const kPushStillOffMessage =
    'Notifications stay off. You can turn them on any time in your Profile.';
const kPushFailedMessage = "Couldn't change notifications. Please try again.";

/// SharedPreferences: when the submit reminder was last shown / the Notice
/// Board card was last closed (ms since epoch).
const kPushSubmitAskedAtKey = 'push_submit_asked_at_v1';
const kPushCardClosedAtKey = 'push_card_closed_at_v1';

/// Several entries submitted on one day ask once.
const kPushSubmitGap = Duration(days: 1);

/// A closed Notice Board card stays away this long.
const kPushCardGap = Duration(days: 14);

/// Whether notifications are allowed on this phone.
enum PushPermission { on, off }

/// True when a reminder last shown/closed at [lastMs] may appear again.
/// A time in the future (phone clock changed) counts as due.
bool pushReminderDue(int? lastMs, DateTime now, Duration gap) {
  if (lastMs == null) {
    return true;
  }
  final elapsed = now.difference(DateTime.fromMillisecondsSinceEpoch(lastMs));
  return elapsed.isNegative || elapsed >= gap;
}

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

/// Opens the page a notification points to (tapped push or list row).
void openPushRoute(BuildContext context, PushRoute route) {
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

// ---------------------------------------------------------------------------
// Service
// ---------------------------------------------------------------------------

class PushNotifications {
  PushNotifications._();

  static bool _started = false;
  static String? _token;
  static final _subscriptions = <StreamSubscription<Object?>>[];
  static StreamSubscription<String>? _tokenRefresh;
  static AppLifecycleListener? _lifecycle;
  static Future<void>? _registering;
  static bool _asking = false;

  /// Notifications on/off on this phone; null until known (and always null
  /// where push is not supported). Follows changes made in phone settings.
  static final ValueNotifier<PushPermission?> permission = ValueNotifier(null);

  static void _setPermission(AuthorizationStatus status) => permission.value =
      pushAllowed(status) ? PushPermission.on : PushPermission.off;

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
        final allow = await _showPushDialog(
          context,
          title: kPushPromptTitle,
          message: kPushPromptMessage,
          confirmText: kPushPromptAllowText,
        );
        if (allow) {
          status = (await messaging.requestPermission()).authorizationStatus;
        }
      }

      _setPermission(status);
      if (pushAllowed(status)) {
        await _register(messaging);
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

  /// Re-reads the phone's permission (page opened, app back from settings) and
  /// registers the device when notifications were just turned on. Never throws.
  static Future<void> refresh() async {
    if (!pushSupported) {
      return;
    }
    try {
      final messaging = FirebaseMessaging.instance;
      final status =
          (await messaging.getNotificationSettings()).authorizationStatus;
      _setPermission(status);
      if (pushAllowed(status) && _started) {
        await _register(messaging);
      }
    } catch (e) {
      debugPrint('Push: refresh failed: $e');
    }
  }

  /// The driver tapped "Turn on": shows the phone's permission box, or offers
  /// the phone settings when the phone will not ask again. Never throws.
  static Future<void> turnOn(BuildContext context) async {
    if (!pushSupported || _asking) {
      return;
    }
    _asking = true;
    try {
      final messaging = FirebaseMessaging.instance;
      if (!_started) {
        _started = true;
        _listen(messaging);
      }
      final status = (await messaging.requestPermission()).authorizationStatus;
      _setPermission(status);
      if (pushAllowed(status)) {
        if (context.mounted) {
          showAppMessage(context, kPushOnMessage, type: AppMessageType.success);
        }
        await _register(messaging);
        return;
      }
      // Android only: true = refused once, the phone can still ask again.
      // Otherwise (refused twice, switched off in settings, Android 12 and
      // older, iOS) only the phone settings can turn it on.
      final canAskAgain =
          await Permission.notification.shouldShowRequestRationale;
      if (!context.mounted) {
        return;
      }
      if (canAskAgain) {
        showAppMessage(context, kPushStillOffMessage,
            type: AppMessageType.info);
        return;
      }
      final open = await _showPushDialog(
        context,
        title: kPushSettingsTitle,
        message: kPushSettingsMessage,
        confirmText: kPushSettingsOpenText,
      );
      if (open) {
        // Coming back runs [refresh] through the lifecycle listener.
        await openAppSettings();
      }
    } catch (e) {
      debugPrint('Push: turn on failed: $e');
      if (context.mounted) {
        showAppMessage(context, kPushFailedMessage);
      }
    } finally {
      _asking = false;
    }
  }

  /// Opens this app's page in the phone settings (to turn notifications off).
  static Future<void> openPhoneSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('Push: open settings failed: $e');
    }
  }

  /// After an entry was submitted and the app moved to Events: offers to turn
  /// notifications on when they are off, at most once per [kPushSubmitGap].
  /// Fire and forget: never throws, never delays the submit.
  static void remindAfterSubmit() => unawaited(_remindAfterSubmit());

  static Future<void> _remindAfterSubmit() async {
    if (!pushSupported || !_started) {
      return;
    }
    try {
      // Let the page change finish first (it would close the dialog).
      await Future<void>.delayed(const Duration(milliseconds: 800));
      await refresh();
      if (permission.value != PushPermission.off || !_started) {
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      if (!pushReminderDue(
          prefs.getInt(kPushSubmitAskedAtKey), now, kPushSubmitGap)) {
        return;
      }
      final context = appNavigatorKey.currentContext;
      if (context == null || !context.mounted) {
        return;
      }
      await prefs.setInt(kPushSubmitAskedAtKey, now.millisecondsSinceEpoch);
      if (!context.mounted) {
        return;
      }
      final yes = await _showPushDialog(
        context,
        title: kPushSubmitTitle,
        message: kPushSubmitMessage,
        confirmText: kPushTurnOnText,
      );
      if (yes && context.mounted) {
        await turnOn(context);
      }
    } catch (e) {
      debugPrint('Push: submit reminder failed: $e');
    }
  }

  /// False while the Notice Board card was closed less than [kPushCardGap] ago.
  static Future<bool> noticeCardDue() async {
    if (!pushSupported) {
      return false;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      return pushReminderDue(
          prefs.getInt(kPushCardClosedAtKey), DateTime.now(), kPushCardGap);
    } catch (e) {
      debugPrint('Push: card check failed: $e');
      return false;
    }
  }

  static Future<void> closeNoticeCard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
          kPushCardClosedAtKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('Push: card close failed: $e');
    }
  }

  /// Registers this device once; later calls retry only if that failed.
  static Future<void> _register(FirebaseMessaging messaging) => _registering ??=
      _doRegister(messaging).whenComplete(() => _registering = null);

  static Future<void> _doRegister(FirebaseMessaging messaging) async {
    _tokenRefresh ??= messaging.onTokenRefresh.listen(
      _saveToken,
      onError: (Object e) => debugPrint('Push: token refresh error: $e'),
    );
    if (_token != null) {
      return;
    }
    final token = await _getToken(messaging);
    // Signed out meanwhile: don't register for the old user.
    if (token != null && _started) {
      await _saveToken(token);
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
    // First, so nothing registers this device again while signing out.
    _started = false;
    _lifecycle?.dispose();
    _lifecycle = null;
    unawaited(_tokenRefresh?.cancel());
    _tokenRefresh = null;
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
    permission.value = null;
  }

  static Future<void> _unregister() async {
    // A registration still running would store the token after its removal.
    await _registering;
    final token = _token;
    if (token == null) {
      return;
    }
    await _callRegisterDevice(token, register: false);
    await FirebaseMessaging.instance.deleteToken();
  }

  static void _listen(FirebaseMessaging messaging) {
    // Back from the phone settings: pick up a changed permission.
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(refresh()));
    // App open: the system shows nothing, so show our styled message.
    _subscriptions.add(FirebaseMessaging.onMessage.listen((message) {
      MyNotifications.onArrival();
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
    // Stored message (N2): opening the push counts as reading it.
    final id = message.data['notification_id'];
    if (id is String && id.isNotEmpty) {
      unawaited(MyNotifications.markRead([id]));
    }
    final route = pushRouteFromData(message.data);
    final context = appNavigatorKey.currentContext;
    if (route == null || context == null) {
      return;
    }
    openPushRoute(context, route);
  }

  static Future<bool> _showPushDialog(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmText,
  }) async {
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
            title,
            style: theme.titleMedium.override(letterSpacing: 0.0),
          ),
          content: Text(
            message,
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
                confirmText,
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
