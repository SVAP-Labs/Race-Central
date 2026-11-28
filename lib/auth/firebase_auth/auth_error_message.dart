/// Plain-language text for a Firebase Auth error code, shown to the user
/// instead of Firebase's raw message.
String authErrorMessage(String code) => switch (code) {
      'INVALID_LOGIN_CREDENTIALS' ||
      'invalid-login-credentials' ||
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'Wrong email or password. Please check and try again.',
      'invalid-email' => 'That email address doesn\'t look right.',
      'missing-email' => 'Please enter your email address.',
      'email-already-in-use' =>
        'An account already exists for this email. Please sign in instead.',
      'weak-password' =>
        'That password is too weak. Use at least 6 characters.',
      'user-disabled' =>
        'This account has been disabled. Please contact support.',
      'too-many-requests' =>
        'Too many attempts. Please wait a few minutes and try again.',
      'network-request-failed' =>
        'No internet connection. Check your connection and try again.',
      'popup-closed-by-user' ||
      'cancelled-popup-request' =>
        'Sign-in was cancelled.',
      'requires-recent-login' =>
        'For your security, please sign in again and retry.',
      _ => 'Something went wrong. Please try again.',
    };
