/// Outcome of deleting the signed-in user's account (task P1, 2026-11-29).
///
/// Delete removes ONLY the Firebase login; Supabase/Firestore data is kept on
/// purpose (user decision 2026-11-29). Callers sign out and leave the page
/// only on [AccountDeleteResult.deleted]. Pure Dart, unit tested.
library;

enum AccountDeleteResult {
  /// Firebase confirmed the delete.
  deleted,

  /// Firebase refused: the last sign-in is too old (`requires-recent-login`).
  requiresRecentLogin,

  /// Any other failure (network, no signed-in user, unknown error).
  failed,
}

/// Success message shown after Firebase confirmed the delete.
const kAccountDeletedMessage = 'Account deleted';

/// Error shown when Firebase needs a fresh sign-in before deleting.
const kAccountDeleteRecentLoginMessage =
    'For security, please log out, log in again and then delete your account.';

/// Error shown for any other delete failure.
const kAccountDeleteFailedMessage =
    'Could not delete your account. Please try again.';

/// Maps a `FirebaseAuthException.code` (null = not a FirebaseAuthException)
/// to a failed [AccountDeleteResult].
AccountDeleteResult accountDeleteFailureFromCode(String? code) =>
    code == 'requires-recent-login'
        ? AccountDeleteResult.requiresRecentLogin
        : AccountDeleteResult.failed;

/// Error message for a failed delete; null for [AccountDeleteResult.deleted].
String? accountDeleteErrorMessage(AccountDeleteResult result) =>
    switch (result) {
      AccountDeleteResult.deleted => null,
      AccountDeleteResult.requiresRecentLogin =>
        kAccountDeleteRecentLoginMessage,
      AccountDeleteResult.failed => kAccountDeleteFailedMessage,
    };
