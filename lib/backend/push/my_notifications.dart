// The driver's stored notifications (N2, 2026-12-25): what `send-push` saved in
// Supabase `user_notifications`, read through the Edge Function
// `my-notifications`, which checks the Firebase login and returns only the
// caller's own messages. Works on every platform, also with push off.

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '/backend/push/push_notifications.dart' show kFirebaseTokenHeader;
import '/backend/supabase/supabase.dart';

const kMyNotificationsFunction = 'my-notifications';

/// Same limits as the Edge Function (`_shared/push_core.ts`).
const kNotificationsPageSize = 50;
const kMarkReadMax = 100;

/// One stored message.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.sentAtRaw,
    required this.read,
    this.data = const {},
  });

  final String id;

  /// Catalogue ID (docs/push-notifications.md), e.g. `N-01`.
  final String type;
  final String title;
  final String body;

  /// Time as sent by the server; also the cursor for older messages (a
  /// DateTime would lose precision on the web).
  final String sentAtRaw;
  final bool read;

  /// Same data as the push: which screen a tap opens.
  final Map<String, dynamic> data;

  DateTime? get sentAt => DateTime.tryParse(sentAtRaw)?.toLocal();

  AppNotification asRead() => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        sentAtRaw: sentAtRaw,
        read: true,
        data: data,
      );

  /// Null when the row has no id (never shown).
  static AppNotification? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    String text(String key) => json[key] is String ? json[key] as String : '';
    final id = text('id');
    if (id.isEmpty) {
      return null;
    }
    final data = json['data'];
    return AppNotification(
      id: id,
      type: text('type'),
      title: text('title'),
      body: text('body'),
      sentAtRaw: text('last_sent_at'),
      read: json['read_at'] != null,
      data: data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }
}

class MyNotifications {
  MyNotifications._();

  /// Unread messages, for the bell. 0 until known.
  static final ValueNotifier<int> unread = ValueNotifier(0);

  /// Goes up when a push arrives while the app is open (the list reloads).
  static final ValueNotifier<int> arrivals = ValueNotifier(0);

  /// Drops answers that were overtaken by a newer request or a login change.
  static int _version = 0;

  /// The call itself; replaced in tests.
  @visibleForTesting
  static Future<Object?> Function(Map<String, Object?> body) invoke = _invoke;

  @visibleForTesting
  static void resetForTest() {
    invoke = _invoke;
    clear();
  }

  static Future<Object?> _invoke(Map<String, Object?> body) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Not logged in');
    }
    final response = await SupaFlow.client.functions.invoke(
      kMyNotificationsFunction,
      body: body,
      headers: {kFirebaseTokenHeader: idToken},
    );
    return response.data;
  }

  /// Signing out: the next user must not see this count.
  static void clear() {
    _version++;
    unread.value = 0;
  }

  /// Newest messages, or those older than [before]. Throws when it fails.
  static Future<List<AppNotification>> fetch({AppNotification? before}) async {
    final version = ++_version;
    final json = await invoke({
      'action': 'list',
      if (before != null) 'before': before.sentAtRaw,
    });
    if (json is! Map || json['items'] is! List) {
      throw const FormatException('my-notifications: unexpected answer');
    }
    _setUnread(json, version);
    return [
      for (final item in json['items'] as List)
        if (AppNotification.fromJson(item) case final n?) n,
    ];
  }

  /// Updates the bell. Never throws; keeps the last count when it fails.
  static Future<void> refreshUnread() async {
    final version = ++_version;
    try {
      final json = await invoke({'action': 'count'});
      if (json is Map) {
        _setUnread(json, version);
      }
    } catch (e) {
      debugPrint('Notifications: count failed: $e');
    }
  }

  static void _setUnread(Map<dynamic, dynamic> json, int version) {
    final count = json['unread'];
    if (version == _version && count is num) {
      unread.value = count.toInt();
    }
  }

  /// Marks messages as read (the bell follows at once). Never throws; if it
  /// fails the bell goes back to the server's count.
  static Future<void> markRead(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    _version++;
    final left = unread.value - ids.length;
    unread.value = left < 0 ? 0 : left;
    try {
      for (var i = 0; i < ids.length; i += kMarkReadMax) {
        await invoke({
          'action': 'mark_read',
          'ids': ids.skip(i).take(kMarkReadMax).toList(),
        });
      }
    } catch (e) {
      debugPrint('Notifications: mark read failed: $e');
    }
    await refreshUnread();
  }

  /// A push arrived while the app is open.
  static void onArrival() {
    arrivals.value++;
    unawaited(refreshUnread());
  }
}
