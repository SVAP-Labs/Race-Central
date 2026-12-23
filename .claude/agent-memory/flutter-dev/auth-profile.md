---
name: auth-profile
description: Auth/profile screens: role writes, profile load pattern, DOB helpers, account delete flow, Firestore user keys, profile photos (flutter-dev)
metadata:
  type: project
---

Role/profile rules themselves are CLAUDE.md rule 4. Uploads: [[upload-component]].

- 2026-11-27 (R7) `edit_profile_auth2_widget.dart` (component in Auth2CreateProfile) writes `currentUserDocument?.role ?? Driver` to both app_users.role (`.name`) and Firestore. Signup (`auth2_create_widget.dart`) still writes Driver; Auth2EditProfile page writes no role.
- 2026-11-27 Auth pages don't get `UserRole` from `/backend/backend.dart`; import `/backend/schema/enums/enums.dart` explicitly.
- 2026-11-29 Auth/profile widget files are CRLF and not dart-formatted with the local formatter (format = big diff) — edit by hand/script keeping `\r\n`.
- 2026-11-29 (PR1) Profile-form helpers: `lib/authentication/profile_form_helpers.dart` (`profileTitleInitial`, `dobAfterPicker` cancel keeps value, `dobPickerInitialDate` clamped, `dobToSave` picked ?? stored). Reuse for any DOB picker.
- 2026-11-29 (PR1) Edit Profile waits for the Firestore user doc via `waitForUserLoaded(UserRoleSource.firestore())` (role_guard.dart) and fills controllers once in `_fillFromUserDocument`; Form not built until `_profileLoaded`. `debugRoleSourceOverride` is @visibleForTesting — can't be used outside role_guard.dart in lib.
- 2026-11-29 (PR1 follow-up) Create Profile component `edit_profile_auth2_widget.dart` uses the same load pattern as Edit Profile (`_loadProfile` → `_fillFromUserDocument`, title from `profileTitleInitial`); no back button there, so the timeout card has a "Try again" FFButton that re-runs `_loadProfile`. The component has no seam for faking `currentUserDocument` (no widget test).
- 2026-12-23 (UP1 P1/P2) Profile photos use `AppFileUpload` (url = new upload != '' ? new : currentUserPhoto, inside AuthUserStreamWidget); pins: test/unit/authentication/profile_photo_save_test.dart.
- 2026-12-05 Firestore users map keys are the stored names, not Dart names: `preffered_entry_number`, `Address.Address_Lane/Street_Lane/State/city/pincode/country`, `event_Emegency_Details.emergency_name/emergency_phone/relationship/emergency_email`. `createUsersRecordData` is pure → unit-testable without Firebase.

## Account delete

- 2026-11-29 (P1) `FirebaseAuthManager.deleteUser` now returns `AccountDeleteResult` (`lib/auth/account_delete.dart`) and shows no snackbar; callers (user_profile_page, auth2_profile) sign out only on `deleted`. AuthManager interface still `Future deleteUser` (covariant override).
- 2026-11-30 (A3) Delete Account flow is ONE shared function `runAccountDeleteFlow(context)` in `lib/auth/account_delete_flow.dart` (themed confirm + password dialogs, router hold, messages, sign-out → Login); both profile pages (user_profile_page, auth_2_profile) only keep their `_deletingAccount` guard around it. Pure orchestration `deleteAccountWithReauth` + enums/strings in `lib/auth/account_delete.dart` (tests: test/unit/auth/account_delete*_test.dart).
- 2026-11-30 (A3) `router.prepareAuthEvent()` is called right before EACH delete attempt (not once before the flow): `AppStateNotifier.update()` resets notifyOnAuthChange to true on any auth event, so a hold set before the password dialog/reauth could be lost.
- 2026-11-30 Firebase wrong-password on reauth comes as `invalid-credential` on newer SDKs (email enumeration protection), also `wrong-password` / `invalid-login-credentials`; mapped in `accountReauthFailureFromCode`.
- Pre-existing analyzer warning: `override_on_non_overriding_member` on `updatePassword` in firebase_auth_manager.dart (part of the baseline; current count in project-log.md).
