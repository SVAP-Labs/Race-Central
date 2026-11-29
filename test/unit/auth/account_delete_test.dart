// P1 (2026-11-29): account delete result -> message mapping.
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/auth/account_delete.dart';

void main() {
  group('accountDeleteFailureFromCode', () {
    test('requires-recent-login maps to requiresRecentLogin', () {
      expect(accountDeleteFailureFromCode('requires-recent-login'),
          AccountDeleteResult.requiresRecentLogin);
    });

    test('any other code or no code maps to failed', () {
      for (final code in [
        null,
        '',
        'network-request-failed',
        'user-not-found',
        'Requires-Recent-Login',
      ]) {
        expect(accountDeleteFailureFromCode(code), AccountDeleteResult.failed,
            reason: 'code: $code');
      }
    });
  });

  group('accountDeleteErrorMessage', () {
    test('deleted has no error message', () {
      expect(accountDeleteErrorMessage(AccountDeleteResult.deleted), isNull);
    });

    test('recent login asks to log out and in again', () {
      expect(
        accountDeleteErrorMessage(AccountDeleteResult.requiresRecentLogin),
        'For security, please log out, log in again and then delete your account.',
      );
    });

    test('other failures get the generic message', () {
      expect(
        accountDeleteErrorMessage(AccountDeleteResult.failed),
        'Could not delete your account. Please try again.',
      );
    });

    test('success message text', () {
      expect(kAccountDeletedMessage, 'Account deleted');
    });
  });
}
