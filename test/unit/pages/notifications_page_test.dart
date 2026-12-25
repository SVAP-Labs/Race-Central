// Notifications list + bell (N2, 2026-12-25) against a fake `my-notifications`.
// No Firebase / Supabase.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:race_central/backend/push/my_notifications.dart';
import 'package:race_central/backend/push/push_notifications.dart';
import 'package:race_central/components/notifications_bell.dart';
import 'package:race_central/pages/user_pages/notifications_page/notifications_page_widget.dart';
import 'package:race_central/pages/user_pages/race_history/race_history_widgets.dart';

String _read(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

Map<String, Object?> _row(int i,
        {bool read = false, String type = 'N-01', Object? data}) =>
    {
      'id': 'id$i',
      'type': type,
      'title': 'Title $i',
      'body': 'Body $i',
      'last_sent_at': '2026-12-25T10:00:00.${100000 + i}+00:00',
      'read_at': read ? '2026-12-25T11:00:00+00:00' : null,
      'data': data ??
          {'screen': 'noticeboard', 'event_id': 'e1', 'event_name': 'R2'},
    };

/// Fake server: pages of rows, unread count, and every call made.
class _Server {
  _Server(this.pages, {this.unread = 0});

  List<List<Map<String, Object?>>> pages;
  int unread;
  bool fail = false;
  final calls = <Map<String, Object?>>[];

  Iterable<Map<String, Object?>> of(String action) =>
      calls.where((c) => c['action'] == action);

  Future<Object?> call(Map<String, Object?> body) async {
    calls.add(body);
    if (fail) {
      throw Exception('offline');
    }
    switch (body['action']) {
      case 'list':
        return {
          'items': pages[body.containsKey('before') ? 1 : 0],
          'unread': unread,
        };
      case 'count':
        return {'unread': unread};
      default:
        unread -= (body['ids']! as List).length;
        return {'ok': true};
    }
  }
}

Future<void> _pump(WidgetTester tester, Widget home,
    {double width = 400, double textScale = 1.0}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => home),
    GoRoute(
      name: 'notificationsPage',
      path: '/notifications',
      builder: (_, __) => const Scaffold(body: Text('LIST')),
    ),
    GoRoute(
      name: 'noticeBoardPage',
      path: '/NoticeBoard',
      builder: (_, s) =>
          Scaffold(body: Text('BOARD ${s.uri.queryParameters['eventId']}')),
    ),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(
    routerConfig: router,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: true,
      ),
      child: child!,
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  tearDown(MyNotifications.resetForTest);

  _Server serve(List<List<Map<String, Object?>>> pages, {int unread = 0}) {
    final server = _Server(pages, unread: unread);
    MyNotifications.invoke = server.call;
    return server;
  }

  group('service', () {
    test('reads rows; skips rows without id; keeps the exact time', () {
      final n = AppNotification.fromJson(_row(7))!;
      expect(n.sentAtRaw, '2026-12-25T10:00:00.100007+00:00');
      expect(n.sentAt!.toUtc().hour, 10);
      expect(n.read, isFalse);
      expect(
          pushRouteFromData(n.data),
          const PushRoute(PushScreen.noticeboard,
              eventId: 'e1', eventName: 'R2'));
      expect(AppNotification.fromJson({'title': 'x'}), isNull);
      expect(AppNotification.fromJson('x'), isNull);
    });

    test('older page sends the last time unchanged', () async {
      final server = serve([
        [_row(1)],
        [_row(2)]
      ]);
      final first = await MyNotifications.fetch();
      await MyNotifications.fetch(before: first.last);
      expect(server.calls.last['before'], '2026-12-25T10:00:00.100001+00:00');
    });

    test('mark read: bell drops at once, 100 ids per call, then re-counts',
        () async {
      final server = serve([[]], unread: 130);
      await MyNotifications.refreshUnread();
      final done =
          MyNotifications.markRead([for (var i = 0; i < 120; i++) '$i']);
      expect(MyNotifications.unread.value, 10);
      await done;
      expect(server.of('mark_read').map((c) => (c['ids']! as List).length),
          [100, 20]);
      expect(MyNotifications.unread.value, 10);
    });

    test('a failed count keeps the last one and never throws', () async {
      final server = serve([[]], unread: 3);
      await MyNotifications.refreshUnread();
      server.fail = true;
      await MyNotifications.refreshUnread();
      expect(MyNotifications.unread.value, 3);
    });

    test('an answer for the previous user is dropped after sign-out', () async {
      final answer = Completer<Object?>();
      MyNotifications.invoke = (_) => answer.future;
      final pending = MyNotifications.refreshUnread();
      MyNotifications.clear();
      answer.complete({'unread': 9});
      await pending;
      expect(MyNotifications.unread.value, 0);
    });
  });

  group('list page', () {
    testWidgets('tap marks read and opens the notice board', (tester) async {
      final server = serve([
        [_row(1), _row(2, read: true)]
      ], unread: 1);
      await _pump(tester, const NotificationsPageWidget());
      expect(find.text('Title 1'), findsOneWidget);
      expect(find.text('Body 2'), findsOneWidget);
      await tester.tap(find.text('Title 1'));
      await tester.pumpAndSettle();
      expect(find.text('BOARD e1'), findsOneWidget);
      expect(server.of('mark_read').single['ids'], ['id1']);
      expect(MyNotifications.unread.value, 0);
    });

    testWidgets('mark all: only unread ones, then the button goes away',
        (tester) async {
      final server = serve([
        [_row(1), _row(2, read: true), _row(3)]
      ], unread: 2);
      await _pump(tester, const NotificationsPageWidget());
      await tester.tap(find.text(kNotificationsMarkAllText));
      await tester.pumpAndSettle();
      expect(server.of('mark_read').single['ids'], ['id1', 'id3']);
      expect(find.text(kNotificationsMarkAllText), findsNothing);
    });

    testWidgets('empty, and error with Retry', (tester) async {
      final server = serve([[]])..fail = true;
      await _pump(tester, const NotificationsPageWidget());
      expect(find.text('Retry'), findsOneWidget);
      server.fail = false;
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text(kNotificationsEmptyTitle), findsOneWidget);
    });

    testWidgets('Show older adds the next page, only after a full page',
        (tester) async {
      serve([
        [for (var i = 0; i < kNotificationsPageSize; i++) _row(i)],
        [_row(90)],
      ]);
      await _pump(tester, const NotificationsPageWidget());
      await tester.ensureVisible(find.text(kNotificationsOlderText));
      await tester.tap(find.text(kNotificationsOlderText));
      await tester.pumpAndSettle();
      expect(find.text('Title 90'), findsOneWidget);
      expect(find.text('Title 0'), findsOneWidget);
      expect(find.text(kNotificationsOlderText), findsNothing);
    });

    testWidgets('a push arriving while open reloads the list', (tester) async {
      final server = serve([
        [_row(1)]
      ]);
      await _pump(tester, const NotificationsPageWidget());
      server.pages = [
        [_row(2), _row(1)]
      ];
      MyNotifications.onArrival();
      await tester.pumpAndSettle();
      expect(find.text('Title 2'), findsOneWidget);
    });

    testWidgets('no overflow on a small phone with large text', (tester) async {
      serve([
        [_row(1), _row(2, read: true, type: 'N-04')]
      ]);
      await _pump(tester, const NotificationsPageWidget(),
          width: 320, textScale: 2.0);
      expect(tester.takeException(), isNull);
    });
  });

  group('bell', () {
    test('badge text', () {
      expect([0, -1, 1, 9, 10, 200].map(unreadBadgeText),
          ['', '', '1', '9', '9+', '9+']);
    });

    testWidgets('shows the count and opens the list', (tester) async {
      serve([[]], unread: 4);
      await _pump(tester,
          Scaffold(appBar: AppBar(actions: const [NotificationsBell()])));
      expect(find.text('4'), findsOneWidget);
      expect(find.byTooltip('Notifications, 4 unread'), findsOneWidget);
      await tester.tap(find.byType(NotificationsBell));
      await tester.pumpAndSettle();
      expect(find.text('LIST'), findsOneWidget);
    });

    for (final (width, scale) in [(320.0, 1.0), (320.0, 2.0), (400.0, 1.1)]) {
      testWidgets('fits next to "Race Day" and Past races ($width, $scale)',
          (tester) async {
        serve([[]], unread: 12);
        await _pump(
          tester,
          Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: const Text('Race Day', style: TextStyle(fontSize: 26)),
              actions: const [NotificationsBell(), PastRacesLink()],
            ),
          ),
          width: width,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(NotificationsBell)).width,
            greaterThanOrEqualTo(48.0));
      });
    }
  });

  group('wiring (source pins)', () {
    test('names match the Edge Function', () {
      final fn = _read('supabase/functions/my-notifications/index.ts');
      final rules = _read('supabase/functions/_shared/push_core.ts');
      expect(fn, contains('"x-firebase-token"'));
      expect(rules, contains('LIST_PAGE_SIZE = $kNotificationsPageSize;'));
      expect(rules, contains('MARK_READ_MAX = $kMarkReadMax;'));
      expect(rules, contains('notification_id: notificationId'));
      expect(_read('lib/backend/push/push_notifications.dart'),
          contains("message.data['notification_id']"));
    });

    test('sign-out clears the count', () {
      expect(_read('lib/auth/firebase_auth/firebase_auth_manager.dart'),
          contains('MyNotifications.clear();'));
    });
  });
}
