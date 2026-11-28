// Widget tests for the Login / Create account / Forgot password forms
// (PG page 2, 2026-11-28).
//
// No Firebase / Supabase and no GoRouter: the pages are pumped in a plain
// MaterialApp. On an invalid form the submit handlers return before touching
// GoRouter.of(context) / authManager (FirebaseAuth.instance), so any call to
// auth would throw "No GoRouter"/"No Firebase App" and fail the test. Each
// test therefore also proves auth is NOT called for invalid input.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/authentication/auth_2_create/auth2_create_widget.dart';
import 'package:race_central/authentication/auth_2_forgot_password/auth2_forgot_password_widget.dart';
import 'package:race_central/authentication/auth_2_login/auth2_login_widget.dart';
import 'package:race_central/flutter_flow/flutter_flow_theme.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // GoogleFonts reports missing bundled fonts asynchronously; ignore only that.
  void ignoreFontErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('GoogleFonts') || msg.contains('google_fonts')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  Future<void> pumpPage(WidgetTester tester, Widget page) async {
    ignoreFontErrors();
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label);

  Future<void> tapButton(WidgetTester tester, String text) async {
    final button = find.text(text).last;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  int autofocusCount(WidgetTester tester) => tester
      .widgetList<TextField>(find.byType(TextField))
      .where((t) => t.autofocus)
      .length;

  void expectErrorStyled(WidgetTester tester, String text) {
    final ctx = tester.element(find.text(text));
    final style = tester.widget<Text>(find.text(text)).style;
    expect(style?.color, FlutterFlowTheme.of(ctx).error,
        reason: '"$text" uses the theme error colour');
  }

  group('Login', () {
    testWidgets('no field errors before the first submit; one autofocus',
        (tester) async {
      await pumpPage(tester, const Auth2LoginWidget());
      expect(find.text('Please enter your email address.'), findsNothing);
      expect(autofocusCount(tester), 1);
      expect(tester.widget<TextField>(field('Email')).autofocus, isTrue);
    });

    testWidgets('empty submit shows both field errors, no auth call',
        (tester) async {
      await pumpPage(tester, const Auth2LoginWidget());
      await tapButton(tester, 'Sign In');

      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);
      expectErrorStyled(tester, 'Please enter your email address.');
      expect(find.byType(Auth2LoginWidget), findsOneWidget);
    });

    testWidgets('errors update while typing after first submit',
        (tester) async {
      await pumpPage(tester, const Auth2LoginWidget());
      await tapButton(tester, 'Sign In');

      await tester.enterText(field('Email'), 'not-an-email');
      await tester.pump();
      expect(find.text('Please enter a valid email address.'), findsOneWidget);

      await tester.enterText(field('Email'), 'driver@example.com');
      await tester.pump();
      expect(find.text('Please enter a valid email address.'), findsNothing);
      expect(find.text('Please enter your password.'), findsOneWidget);
    });

    testWidgets('Enter in email moves to password; Enter in password submits',
        (tester) async {
      await pumpPage(tester, const Auth2LoginWidget());
      await tester.showKeyboard(field('Email'));
      await tester.enterText(field('Email'), 'bad');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      final pwd = tester.widget<TextField>(field('Password'));
      expect(pwd.focusNode?.hasFocus, isTrue);

      // Password empty -> submit via keyboard validates, no auth call.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);
    });

    testWidgets('autofill hints kept (email + password)', (tester) async {
      await pumpPage(tester, const Auth2LoginWidget());
      expect(find.byType(AutofillGroup), findsOneWidget);
      expect(tester.widget<TextField>(field('Email')).autofillHints,
          contains(AutofillHints.email));
      expect(tester.widget<TextField>(field('Password')).autofillHints,
          contains(AutofillHints.password));
    });
  });

  group('Forgot password', () {
    testWidgets('empty submit shows the field error, no reset sent',
        (tester) async {
      await pumpPage(tester, const Auth2ForgotPasswordWidget());
      expect(autofocusCount(tester), 1);
      await tapButton(tester, 'Send Reset Link');

      expect(find.text('Please enter your email address.'), findsOneWidget);
      expectErrorStyled(tester, 'Please enter your email address.');
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('malformed email blocked (Enter key), no dialog',
        (tester) async {
      await pumpPage(tester, const Auth2ForgotPasswordWidget());
      await tester.showKeyboard(field('Email'));
      await tester.enterText(field('Email'), 'driver@example');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email address.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('Create account', () {
    testWidgets('one autofocus; new-password autofill hints', (tester) async {
      await pumpPage(tester, const Auth2CreateWidget());
      expect(autofocusCount(tester), 1);
      expect(tester.widget<TextField>(field('Email')).autofocus, isTrue);
      expect(find.byType(AutofillGroup), findsOneWidget);
      expect(tester.widget<TextField>(field('Password')).autofillHints,
          [AutofillHints.newPassword]);
      expect(tester.widget<TextField>(field('Confirm Password')).autofillHints,
          [AutofillHints.newPassword]);
    });

    testWidgets('empty submit shows all three field errors, no auth call',
        (tester) async {
      await pumpPage(tester, const Auth2CreateWidget());
      await tapButton(tester, 'Create Account');

      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter a password.'), findsOneWidget);
      expect(find.text('Please confirm your password.'), findsOneWidget);
      expectErrorStyled(tester, 'Please enter a password.');
      // Field errors come first; the terms message is not shown yet.
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('short password and mismatch are reported', (tester) async {
      await pumpPage(tester, const Auth2CreateWidget());
      await tester.enterText(field('Email'), 'driver@example.com');
      await tester.enterText(field('Password'), '12345');
      await tester.enterText(field('Confirm Password'), '1234');
      await tapButton(tester, 'Create Account');

      expect(find.text('Use at least 6 characters.'), findsOneWidget);
      expect(find.text("Passwords don't match."), findsOneWidget);
      expect(find.text('Please enter your email address.'), findsNothing);
    });

    testWidgets('valid form but terms unchecked: message, no auth call',
        (tester) async {
      await pumpPage(tester, const Auth2CreateWidget());
      await tester.enterText(field('Email'), 'driver@example.com');
      await tester.enterText(field('Password'), 'secret1');
      await tester.enterText(field('Confirm Password'), 'secret1');
      await tapButton(tester, 'Create Account');

      expect(
          find.text(
              'Please accept the Terms and Conditions to create your account.'),
          findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing,
          reason: 'old dialog replaced by the styled message');
      expect(find.text('Please enter a password.'), findsNothing);
    });

    testWidgets('Enter moves email -> password -> confirm', (tester) async {
      await pumpPage(tester, const Auth2CreateWidget());
      await tester.showKeyboard(field('Email'));
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(
          tester.widget<TextField>(field('Password')).focusNode?.hasFocus,
          isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<TextField>(field('Confirm Password'))
              .focusNode
              ?.hasFocus,
          isTrue);
      // Enter on confirm submits: empty form -> errors, no auth call.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Please enter your email address.'), findsOneWidget);
    });
  });
}
