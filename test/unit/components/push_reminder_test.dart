// Turning notifications on later (2026-12-25): when reminders may show, the
// Profile row, the Notice Board card and the wiring. No Firebase.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/push/push_notifications.dart';
import 'package:race_central/components/push_reminder.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _read(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

const _pages = 'lib/pages/user_pages';

Widget _host(Widget child, {double textScale = 1.0}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(320, 640),
            textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body:
              SingleChildScrollView(child: SizedBox(width: 320, child: child)),
        ),
      ),
    );

void main() {
  group('pushReminderDue', () {
    final now = DateTime(2026, 12, 25, 12);
    int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;

    test('never shown = due', () {
      expect(pushReminderDue(null, now, kPushSubmitGap), isTrue);
    });

    test('waits for the whole gap', () {
      expect(
          pushReminderDue(ago(const Duration(hours: 23)), now, kPushSubmitGap),
          isFalse);
      expect(
          pushReminderDue(ago(const Duration(hours: 24)), now, kPushSubmitGap),
          isTrue);
      expect(pushReminderDue(ago(const Duration(days: 13)), now, kPushCardGap),
          isFalse);
      expect(pushReminderDue(ago(const Duration(days: 14)), now, kPushCardGap),
          isTrue);
    });

    test('a time in the future (clock changed) does not block it', () {
      expect(pushReminderDue(ago(const Duration(days: -3)), now, kPushCardGap),
          isTrue);
    });
  });

  test('closing the notice card hides it, an old close does not', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await PushNotifications.noticeCardDue(), isTrue);
    await PushNotifications.closeNoticeCard();
    expect(await PushNotifications.noticeCardDue(), isFalse);

    SharedPreferences.setMockInitialValues({
      kPushCardClosedAtKey: DateTime.now()
          .subtract(const Duration(days: 15))
          .millisecondsSinceEpoch,
    });
    expect(await PushNotifications.noticeCardDue(), isTrue);
  });

  testWidgets('Profile row follows the permission', (tester) async {
    addTearDown(() => PushNotifications.permission.value = null);
    await tester.pumpWidget(_host(const PushSettingsRow()));
    expect(find.text('-'), findsOneWidget);
    PushNotifications.permission.value = PushPermission.off;
    await tester.pump();
    expect(find.text('Off'), findsOneWidget);
    PushNotifications.permission.value = PushPermission.on;
    await tester.pump();
    expect(find.text('On'), findsOneWidget);
    expect(tester.getSize(find.byType(PushSettingsRow)).height,
        greaterThanOrEqualTo(48.0));
  });

  testWidgets('Notice card: both actions work, no overflow at large text',
      (tester) async {
    var on = 0, closed = 0;
    await tester.pumpWidget(_host(
      PushOffCard(onTurnOn: () => on++, onClose: () => closed++),
      textScale: 2.0,
    ));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text(kPushTurnOnText));
    await tester.tap(find.text(kPushTurnOnText));
    await tester.ensureVisible(find.byTooltip('Close'));
    await tester.tap(find.byTooltip('Close'));
    expect((on, closed), (1, 1));
  });

  group('wiring (source pins)', () {
    test('entry forms remind once, only after the submit went through', () {
      for (final path in [
        '$_pages/meco_pages/meco_registration/meco_registration_widget.dart',
        '$_pages/iame_pages/iame_registration/iame_registration_widget.dart',
        '$_pages/jk_pages/j_k_registration/j_k_registration_widget.dart',
      ]) {
        final src = _read(path);
        const call = 'PushNotifications.remindAfterSubmit();';
        expect(call.allMatches(src), hasLength(1), reason: path);
        final after = src.substring(src.indexOf("'Entry submitted."));
        expect(
          after,
          matches(RegExp(
              r"^'Entry submitted\.[\s\S]{0,700}?context\.goNamed\(\s*UserEventsListPageWidget\s*\.routeName\);\s*PushNotifications\.remindAfterSubmit\(\);")),
          reason: path,
        );
      }
    });

    test('Profile row and Notice Board card are for drivers only', () {
      expect(
        _read('$_pages/user_profile_page/user_profile_page_widget.dart'),
        matches(RegExp(
            r'if \(pushSupported &&\s*currentUserDocument\?\.role == UserRole\.Driver\)\s*const Padding\([\s\S]{0,200}PushSettingsRow\(\)')),
      );
      expect(
        _read(
            '$_pages/function_pages/notice_board/notice_board_page/notice_board_page_widget.dart'),
        contains('if (currentUserDocument?.role != UserRole.Driver) {'),
      );
    });
  });
}
