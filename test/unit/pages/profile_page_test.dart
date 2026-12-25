// Profile page on the shared page template (2026-12-26): the layout is new,
// the actions are the ones from before (source pins). No Firebase.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/pages/user_pages/user_profile_page/profile_view.dart';

const _path =
    'lib/pages/user_pages/user_profile_page/user_profile_page_widget.dart';

void main() {
  final taps = <String>[];

  Future<void> pump(WidgetTester tester,
      {String name = 'Test Driver',
      String email = 'driver@example.com',
      bool notifications = true,
      double width = 400,
      double textScale = 1.0}) async {
    taps.clear();
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: ProfileView(
        name: name,
        email: email,
        photoUrl: '',
        showNotifications: notifications,
        onBack: () => taps.add('back'),
        onEditProfile: () => taps.add('edit'),
        onSupport: () => taps.add('support'),
        onPrivacyPolicy: () => taps.add('privacy'),
        onLogOut: () async => taps.add('logout'),
        onDeleteAccount: () => taps.add('delete'),
      ),
    ));
    await tester.pump();
  }

  testWidgets('every action is there and runs once', (tester) async {
    await pump(tester);
    expect(find.text('Test Driver'), findsOneWidget);
    expect(find.text('driver@example.com'), findsOneWidget);
    expect(find.text(kProfileVersionText), findsOneWidget);
    for (final text in [
      'Edit Profile',
      'Support',
      'Privacy Policy',
      'Log Out',
      'Delete Account',
    ]) {
      await tester.ensureVisible(find.text(text));
      await tester.tap(find.text(text));
      await tester.pump();
    }
    await tester.tap(find.byTooltip('Back'));
    expect(taps, ['edit', 'support', 'privacy', 'logout', 'delete', 'back']);
  });

  testWidgets('Notifications row only when asked for', (tester) async {
    await pump(tester);
    expect(find.text('Notifications'), findsOneWidget);
    await pump(tester, notifications: false);
    expect(find.text('Notifications'), findsNothing);
  });

  testWidgets('empty name and email show a dash', (tester) async {
    await pump(tester, name: '', email: ' ', notifications: false);
    expect(find.text('-'), findsNWidgets(2));
  });

  testWidgets('no overflow: small phone, large text, long values',
      (tester) async {
    await pump(tester,
        name: 'A Very Long Driver Name That Does Not Fit',
        email: 'a.very.long.address.for.a.driver@example-mail.com',
        width: 320,
        textScale: 2.0);
    expect(tester.takeException(), isNull);
  });

  test('actions are unchanged (source pins)', () {
    final src = File(_path).readAsStringSync().replaceAll('\r\n', '\n');
    // Scrutineers go to their landing page, drivers pop.
    expect(
        src,
        matches(RegExp(
            r'role != UserRole\.Driver\) \{\s*context\.goNamed\(ScruitneerLandingWidget\.routeName\);\s*\} else \{\s*context\.safePop\(\);')));
    expect(
        src,
        matches(RegExp(
            r'canPop: currentUserDocument\?\.role == UserRole\.Driver &&\s*hasPageBelow\(context\)')));
    // Log out: order matters.
    final steps = [
      'prepareAuthEvent()',
      'await authManager.signOut()',
      'clearRedirectLocation()',
      'goNamedAuth(Auth2LoginWidget.routeName',
    ].map(src.indexOf).toList();
    expect(steps, everyElement(isNonNegative));
    expect(steps, [...steps]..sort());
    // Delete: one run at a time.
    expect(src, contains('if (_deletingAccount) {'));
    expect(src, contains('await runAccountDeleteFlow(context);'));
    expect(src, contains('pushNamed(Auth2EditProfileWidget.routeName)'));
    expect(src, contains('https://ranbolt.com/RaceCentral_PrivacyPolicy'));
    expect(src, contains('SupportAlertWidget()'));
  });
}
