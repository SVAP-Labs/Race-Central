/// Field validators shared by the Login, Create account and Forgot password
/// pages. Each returns the error text to show under the field, or null.

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Firebase's own minimum password length.
const kMinPasswordLength = 6;

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) {
    return 'Please enter your email address.';
  }
  if (!_emailPattern.hasMatch(email)) {
    return 'Please enter a valid email address.';
  }
  return null;
}

/// Password on the Login page: only required (existing accounts may predate
/// any length rule).
String? validateLoginPassword(String? value) =>
    (value ?? '').isEmpty ? 'Please enter your password.' : null;

/// Password for a new account.
String? validateNewPassword(String? value) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Please enter a password.';
  }
  if (password.length < kMinPasswordLength) {
    return 'Use at least $kMinPasswordLength characters.';
  }
  return null;
}

String? validateConfirmPassword(String? value, String? password) {
  if ((value ?? '').isEmpty) {
    return 'Please confirm your password.';
  }
  if (value != password) {
    return 'Passwords don\'t match.';
  }
  return null;
}

/// True when [entered] is the email of the account that is already signed in
/// (Firebase treats emails case-insensitively).
bool isSameEmail(String entered, String signedIn) =>
    signedIn.isNotEmpty &&
    entered.trim().toLowerCase() == signedIn.trim().toLowerCase();
