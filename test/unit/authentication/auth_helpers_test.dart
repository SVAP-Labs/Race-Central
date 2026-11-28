// Tests for the auth-page helpers added in PG page 2 (Login / Create account /
// Forgot password, 2026-11-28). Pure functions only — no Firebase/Supabase.

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/auth/firebase_auth/auth_error_message.dart';
import 'package:race_central/authentication/auth_validators.dart';
import 'package:race_central/backend/schema/enums/enums.dart';
import 'package:race_central/backend/user_setup.dart';

void main() {
  group('validateEmail', () {
    test('empty or blank asks for the email', () {
      for (final v in [null, '', '   ']) {
        expect(validateEmail(v), 'Please enter your email address.');
      }
    });
    test('malformed emails are rejected', () {
      for (final v in ['abc', 'a@b', '@b.com', 'a b@c.com', 'a@b .com']) {
        expect(validateEmail(v), 'Please enter a valid email address.',
            reason: v);
      }
    });
    test('valid emails pass, surrounding spaces ignored', () {
      for (final v in ['a@b.co', ' Driver.One@Example.com ', 'x+y@d.in']) {
        expect(validateEmail(v), isNull, reason: v);
      }
    });
  });

  group('passwords', () {
    test('login password is only required (no length rule)', () {
      expect(validateLoginPassword(''), 'Please enter your password.');
      expect(validateLoginPassword(null), 'Please enter your password.');
      expect(validateLoginPassword('1'), isNull);
    });
    test('new password needs at least 6 characters', () {
      expect(validateNewPassword(''), 'Please enter a password.');
      expect(validateNewPassword('12345'), 'Use at least 6 characters.');
      expect(validateNewPassword('123456'), isNull);
    });
    test('confirm password must match', () {
      expect(validateConfirmPassword('', 'secret1'),
          'Please confirm your password.');
      expect(validateConfirmPassword('secret2', 'secret1'),
          "Passwords don't match.");
      expect(validateConfirmPassword('secret1', 'secret1'), isNull);
    });
  });

  group('isSameEmail', () {
    test('case and spaces are ignored', () {
      expect(isSameEmail(' A@B.com ', 'a@b.com'), isTrue);
    });
    test('different email or nobody signed in is false', () {
      expect(isSameEmail('a@b.com', 'c@d.com'), isFalse);
      expect(isSameEmail('a@b.com', ''), isFalse);
    });
  });

  group('authErrorMessage', () {
    test('credential errors read as wrong email or password', () {
      for (final code in [
        'INVALID_LOGIN_CREDENTIALS',
        'invalid-login-credentials',
        'invalid-credential',
        'wrong-password',
        'user-not-found',
      ]) {
        expect(authErrorMessage(code),
            'Wrong email or password. Please check and try again.',
            reason: code);
      }
    });
    test('known codes get plain text, never raw Firebase text', () {
      expect(authErrorMessage('email-already-in-use'),
          contains('already exists'));
      expect(authErrorMessage('network-request-failed'),
          contains('internet connection'));
      expect(authErrorMessage('too-many-requests'), contains('Too many'));
    });
    test('unknown code falls back to a generic message', () {
      expect(authErrorMessage('some-new-code'),
          'Something went wrong. Please try again.');
      expect(authErrorMessage(''), 'Something went wrong. Please try again.');
    });
  });

  group('signup data (pins what signup wrote before the fix)', () {
    test('new signups get Driver; an existing role is kept', () {
      expect(signupRole(null), UserRole.Driver);
      expect(signupRole(UserRole.Scruitneer), UserRole.Scruitneer);
      expect(signupRole(UserRole.Driver), UserRole.Driver);
    });
    test('app_users row has the same four fields as before', () {
      final row = newAppUserRowData(
        firebaseUid: 'uid-1',
        email: 'driver@example.com',
        role: UserRole.Driver,
        createdAt: DateTime(2026, 11, 28, 10, 30),
      );
      expect(row.keys.toSet(), {'firebase_uid', 'created_at', 'emailID', 'role'});
      expect(row['firebase_uid'], 'uid-1');
      expect(row['emailID'], 'driver@example.com');
      expect(row['role'], 'Driver');
      expect(row['created_at'], isA<String>());
    });
  });
}
