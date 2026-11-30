/// Outcome of deleting the signed-in user's account (task P1, 2026-11-29;
/// in-flow re-authentication added by A3, 2026-11-30).
///
/// Delete removes ONLY the Firebase login; Supabase/Firestore data is kept on
/// purpose (user decision 2026-11-29). Callers sign out and leave the page
/// only on [AccountDeleteResult.deleted]. Pure Dart, unit tested.
library;

enum AccountDeleteResult {
  /// Firebase confirmed the delete.
  deleted,

  /// Firebase refused: the last sign-in is too old (`requires-recent-login`)
  /// and the user can't re-enter a password here (no email/password login).
  requiresRecentLogin,

  /// Re-authentication failed: the password entered was wrong.
  wrongPassword,

  /// The user closed the password dialog: nothing happened, no message.
  cancelled,

  /// Any other failure (network, no signed-in user, unknown error).
  failed,
}

/// Outcome of re-authenticating with the account password.
enum AccountReauthResult {
  /// Firebase accepted the password.
  ok,

  /// Firebase rejected the password.
  wrongPassword,

  /// Any other failure (network, too many attempts, no user/email).
  failed,
}

/// Confirm dialog title.
const kAccountDeleteConfirmTitle = 'Delete account?';

/// Confirm dialog text: says what is removed, what is kept and how to ask
/// for full erasure (App Store guideline 5.1.1(v), A3 2026-11-30).
const kAccountDeleteConfirmMessage =
    'Deleting your account removes your login. Your event registrations, '
    'scrutiny and results history are kept by the event organisers for '
    'their records. To ask for these to be erased too, write to '
    'admin@ranbolt.com.';

/// Cancel button text (confirm and password dialogs).
const kAccountDeleteCancelText = 'Cancel';

/// Destructive button text (confirm and password dialogs).
const kAccountDeleteConfirmText = 'Delete account';

/// Password dialog title.
const kAccountDeletePasswordTitle = 'Confirm your password';

/// Password dialog text for the signed-in [email].
String accountDeletePasswordPrompt(String? email) =>
    (email == null || email.isEmpty)
        ? 'For your security, enter your password to delete your account.'
        : 'For your security, enter the password for $email to delete your '
            'account.';

/// Password field validation message.
const kAccountDeletePasswordRequired = 'Please enter your password.';

/// Success message shown after Firebase confirmed the delete.
const kAccountDeletedMessage = 'Account deleted';

/// Error shown when Firebase needs a fresh sign-in and the user has no
/// password login to re-enter here (e.g. Google sign-in).
const kAccountDeleteRecentLoginMessage =
    'For security, please log out, log in again and then delete your account.';

/// Error shown when the re-entered password was wrong.
const kAccountDeleteWrongPasswordMessage =
    'Wrong password. Your account was not deleted. Please try again.';

/// Error shown for any other delete failure.
const kAccountDeleteFailedMessage =
    'Could not delete your account. Please try again.';

/// Maps a `FirebaseAuthException.code` (null = not a FirebaseAuthException)
/// to a failed [AccountDeleteResult].
AccountDeleteResult accountDeleteFailureFromCode(String? code) =>
    code == 'requires-recent-login'
        ? AccountDeleteResult.requiresRecentLogin
        : AccountDeleteResult.failed;

/// Maps a `FirebaseAuthException.code` from re-authentication to a failed
/// [AccountReauthResult]. Newer Firebase SDKs report a wrong password as
/// `invalid-credential` (email enumeration protection).
AccountReauthResult accountReauthFailureFromCode(String? code) =>
    switch (code) {
      'wrong-password' ||
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'INVALID_LOGIN_CREDENTIALS' =>
        AccountReauthResult.wrongPassword,
      _ => AccountReauthResult.failed,
    };

/// Error message for a delete result; null when no message is shown
/// ([AccountDeleteResult.deleted] has its own success message,
/// [AccountDeleteResult.cancelled] shows nothing).
String? accountDeleteErrorMessage(AccountDeleteResult result) =>
    switch (result) {
      AccountDeleteResult.deleted => null,
      AccountDeleteResult.cancelled => null,
      AccountDeleteResult.requiresRecentLogin =>
        kAccountDeleteRecentLoginMessage,
      AccountDeleteResult.wrongPassword => kAccountDeleteWrongPasswordMessage,
      AccountDeleteResult.failed => kAccountDeleteFailedMessage,
    };

/// Deletes the account, re-authenticating in-flow when Firebase asks for a
/// recent login (A3, 2026-11-30).
///
/// - [deleteAccount] tries the delete once and reports the result.
/// - [hasPasswordLogin]: the user has an email/password login. Without it
///   the `requiresRecentLogin` result is returned unchanged ("sign in
///   again" message).
/// - [askPassword] shows the password dialog; null or empty = cancelled.
/// - [reauthenticate] re-authenticates with that password.
///
/// After a successful re-authentication the delete is retried exactly once
/// and its result returned as is.
Future<AccountDeleteResult> deleteAccountWithReauth({
  required Future<AccountDeleteResult> Function() deleteAccount,
  required bool Function() hasPasswordLogin,
  required Future<String?> Function() askPassword,
  required Future<AccountReauthResult> Function(String password)
      reauthenticate,
}) async {
  final first = await deleteAccount();
  if (first != AccountDeleteResult.requiresRecentLogin || !hasPasswordLogin()) {
    return first;
  }
  final password = await askPassword();
  if (password == null || password.isEmpty) {
    return AccountDeleteResult.cancelled;
  }
  final reauth = await reauthenticate(password);
  switch (reauth) {
    case AccountReauthResult.wrongPassword:
      return AccountDeleteResult.wrongPassword;
    case AccountReauthResult.failed:
      return AccountDeleteResult.failed;
    case AccountReauthResult.ok:
      return deleteAccount();
  }
}
