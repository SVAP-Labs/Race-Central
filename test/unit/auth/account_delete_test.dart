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

  // A3 (2026-11-30): in-flow re-authentication (fakes only, no Firebase).
  group('accountReauthFailureFromCode', () {
    test('wrong password codes map to wrongPassword', () {
      for (final code in [
        'wrong-password',
        'invalid-credential',
        'invalid-login-credentials',
        'INVALID_LOGIN_CREDENTIALS',
      ]) {
        expect(accountReauthFailureFromCode(code),
            AccountReauthResult.wrongPassword,
            reason: 'code: $code');
      }
    });

    test('other codes map to failed', () {
      for (final code in [
        null,
        'network-request-failed',
        'too-many-requests',
        'user-mismatch',
      ]) {
        expect(accountReauthFailureFromCode(code), AccountReauthResult.failed,
            reason: 'code: $code');
      }
    });
  });

  group('A3 messages', () {
    test('wrong password has a message, cancel has none', () {
      expect(accountDeleteErrorMessage(AccountDeleteResult.wrongPassword),
          'Wrong password. Your account was not deleted. Please try again.');
      expect(accountDeleteErrorMessage(AccountDeleteResult.cancelled), isNull);
    });

    test('confirm dialog says what is kept and how to ask for erasure', () {
      expect(
          kAccountDeleteConfirmMessage,
          'Deleting your account removes your login. Your event registrations, '
          'scrutiny and results history are kept by the event organisers for '
          'their records. To ask for these to be erased too, write to '
          'admin@ranbolt.com.');
      expect(kAccountDeleteCancelText, 'Cancel');
      expect(kAccountDeleteConfirmText, 'Delete account');
    });

    test('password prompt names the email when known', () {
      expect(accountDeletePasswordPrompt('a@b.com'), contains('a@b.com'));
      expect(accountDeletePasswordPrompt(null), isNot(contains('null')));
      expect(accountDeletePasswordPrompt(''), isNot(contains('for  ')));
    });
  });

  group('deleteAccountWithReauth', () {
    late List<String> calls;
    late List<AccountDeleteResult> deleteResults;

    setUp(() {
      calls = [];
      deleteResults = [];
    });

    Future<AccountDeleteResult> run({
      bool hasPassword = true,
      String? password = 'secret',
      AccountReauthResult reauth = AccountReauthResult.ok,
    }) =>
        deleteAccountWithReauth(
          deleteAccount: () async {
            calls.add('delete');
            return deleteResults.removeAt(0);
          },
          hasPasswordLogin: () {
            calls.add('hasPassword');
            return hasPassword;
          },
          askPassword: () async {
            calls.add('ask');
            return password;
          },
          reauthenticate: (p) async {
            calls.add('reauth:$p');
            return reauth;
          },
        );

    test('delete succeeds first time: no password asked', () async {
      deleteResults = [AccountDeleteResult.deleted];
      expect(await run(), AccountDeleteResult.deleted);
      expect(calls, ['delete']);
    });

    test('other failure first time: returned as is, no password asked',
        () async {
      deleteResults = [AccountDeleteResult.failed];
      expect(await run(), AccountDeleteResult.failed);
      expect(calls, ['delete']);
    });

    test('recent login -> password -> reauth ok -> delete retried once',
        () async {
      deleteResults = [
        AccountDeleteResult.requiresRecentLogin,
        AccountDeleteResult.deleted,
      ];
      expect(await run(), AccountDeleteResult.deleted);
      expect(
          calls, ['delete', 'hasPassword', 'ask', 'reauth:secret', 'delete']);
    });

    test('retry result is returned as is (no second retry)', () async {
      deleteResults = [
        AccountDeleteResult.requiresRecentLogin,
        AccountDeleteResult.failed,
      ];
      expect(await run(), AccountDeleteResult.failed);
      expect(calls.where((c) => c == 'delete'), hasLength(2));
    });

    test('wrong password: no retry (user stays logged in)', () async {
      deleteResults = [AccountDeleteResult.requiresRecentLogin];
      expect(await run(reauth: AccountReauthResult.wrongPassword),
          AccountDeleteResult.wrongPassword);
      expect(calls, ['delete', 'hasPassword', 'ask', 'reauth:secret']);
    });

    test('reauth fails otherwise: failed, no retry', () async {
      deleteResults = [AccountDeleteResult.requiresRecentLogin];
      expect(await run(reauth: AccountReauthResult.failed),
          AccountDeleteResult.failed);
      expect(calls, ['delete', 'hasPassword', 'ask', 'reauth:secret']);
    });

    test('cancel (null) or empty password: cancelled, nothing else runs',
        () async {
      for (final pw in [null, '']) {
        calls = [];
        deleteResults = [AccountDeleteResult.requiresRecentLogin];
        expect(await run(password: pw), AccountDeleteResult.cancelled);
        expect(calls, ['delete', 'hasPassword', 'ask'], reason: 'pw: $pw');
      }
    });

    test('no password login (e.g. Google): keeps the sign-in-again result',
        () async {
      deleteResults = [AccountDeleteResult.requiresRecentLogin];
      expect(await run(hasPassword: false),
          AccountDeleteResult.requiresRecentLogin);
      expect(calls, ['delete', 'hasPassword']);
      expect(accountDeleteErrorMessage(AccountDeleteResult.requiresRecentLogin),
          kAccountDeleteRecentLoginMessage);
    });
  });
}
