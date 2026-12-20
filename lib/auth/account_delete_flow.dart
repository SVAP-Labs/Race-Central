// Delete Account flow shared by the Driver/Scrutineer profile pages
// (user_profile_page, auth_2_profile). A3, 2026-11-30.
//
// Confirm dialog (says which records are kept) -> delete -> when Firebase
// asks for a recent login and the user has an email/password login: ask the
// password, re-authenticate, retry the delete once. Only a confirmed delete
// signs out and goes to Login; every other outcome keeps the user logged in
// on the page. The Supabase app_users row is kept on purpose (rule 4).
import '/backend/push/push_notifications.dart';
import 'package:flutter/material.dart';
import 'package:webviewx_plus/webviewx_plus.dart';

import '/auth/account_delete.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/app_message.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';

/// Runs the whole Delete Account flow from a profile page. The caller keeps
/// its own busy guard around this call.
Future<void> runAccountDeleteFlow(BuildContext context) async {
  final confirmed = await showAccountDeleteConfirmDialog(context);
  if (!confirmed || !context.mounted) {
    return;
  }
  final router = GoRouter.of(context);
  final routerAppState = router.appState;
  final result = await deleteAccountWithReauth(
    deleteAccount: () async {
      if (!context.mounted) {
        return AccountDeleteResult.failed;
      }
      // A successful delete signs the user out by itself; hold the router's
      // auth redirect so the message and our own navigation run first.
      router.prepareAuthEvent();
      // Remove this device's notification token while still logged in (the
      // later sign-out can't once the login is deleted).
      await PushNotifications.unregister();
      final deleteResult = await authManager.deleteUser(context);
      // Not deleted: no auth event follows, so let the router react to auth
      // changes again.
      if (deleteResult != AccountDeleteResult.deleted) {
        routerAppState.updateNotifyOnAuthChange(true);
      }
      return deleteResult;
    },
    hasPasswordLogin: () => authManager.currentUserHasPasswordLogin,
    askPassword: () async => context.mounted
        ? showAccountDeletePasswordDialog(context, email: currentUserEmail)
        : null,
    reauthenticate: authManager.reauthenticateWithPassword,
  );
  if (!context.mounted) {
    return;
  }
  // Sign out only after Firebase confirmed the delete; otherwise stay here,
  // logged in (P1).
  if (result != AccountDeleteResult.deleted) {
    final message = accountDeleteErrorMessage(result);
    if (message != null) {
      showAppMessage(context, message);
    }
    return;
  }
  showAppMessage(
    context,
    kAccountDeletedMessage,
    type: AppMessageType.success,
  );
  router.prepareAuthEvent();
  await authManager.signOut();
  if (!context.mounted) {
    return;
  }
  router.clearRedirectLocation();
  context.goNamedAuth(Auth2LoginWidget.routeName, context.mounted);
}

/// Themed confirm dialog; true only when "Delete account" was tapped.
Future<bool> showAccountDeleteConfirmDialog(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final theme = FlutterFlowTheme.of(dialogContext);
      return WebViewAware(
        child: AlertDialog(
          backgroundColor: theme.secondaryBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
          title: Text(
            kAccountDeleteConfirmTitle,
            style: theme.titleMedium.override(letterSpacing: 0.0),
          ),
          content: Text(
            kAccountDeleteConfirmMessage,
            style: theme.bodyMedium.override(letterSpacing: 0.0),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                kAccountDeleteCancelText,
                style: theme.bodyMedium
                    .override(color: theme.secondaryText, letterSpacing: 0.0),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                kAccountDeleteConfirmText,
                style: theme.titleSmall
                    .override(color: theme.error, letterSpacing: 0.0),
              ),
            ),
          ],
        ),
      );
    },
  );
  return result ?? false;
}

/// Themed password dialog; returns the password, or null when cancelled.
Future<String?> showAccountDeletePasswordDialog(
  BuildContext context, {
  String? email,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => WebViewAware(
        child: _AccountDeletePasswordDialog(email: email),
      ),
    );

class _AccountDeletePasswordDialog extends StatefulWidget {
  const _AccountDeletePasswordDialog({this.email});

  final String? email;

  @override
  State<_AccountDeletePasswordDialog> createState() =>
      _AccountDeletePasswordDialogState();
}

class _AccountDeletePasswordDialogState
    extends State<_AccountDeletePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  bool _passwordVisible = false;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.pop(context, _passwordController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderSide: BorderSide(color: color, width: 2.0),
          borderRadius: BorderRadius.circular(12.0),
        );
    return AlertDialog(
      backgroundColor: theme.secondaryBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      title: Text(
        kAccountDeletePasswordTitle,
        style: theme.titleMedium.override(letterSpacing: 0.0),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              accountDeletePasswordPrompt(widget.email),
              style: theme.bodyMedium.override(letterSpacing: 0.0),
            ),
            const SizedBox(height: 16.0),
            TextFormField(
              controller: _passwordController,
              autofocus: true,
              obscureText: !_passwordVisible,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) => (value == null || value.isEmpty)
                  ? kAccountDeletePasswordRequired
                  : null,
              style: theme.bodyLarge.override(letterSpacing: 0.0),
              decoration: InputDecoration(
                labelText: 'Password',
                labelStyle: theme.labelLarge.override(letterSpacing: 0.0),
                enabledBorder: border(theme.alternate),
                focusedBorder: border(theme.primary),
                errorBorder: border(theme.error),
                focusedErrorBorder: border(theme.error),
                filled: true,
                fillColor: theme.primaryBackground,
                errorMaxLines: 2,
                errorStyle: theme.bodySmall
                    .override(color: theme.error, letterSpacing: 0.0),
                suffixIcon: IconButton(
                  tooltip: _passwordVisible ? 'Hide password' : 'Show password',
                  onPressed: () =>
                      setState(() => _passwordVisible = !_passwordVisible),
                  icon: Icon(
                    _passwordVisible
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: theme.secondaryText,
                    size: 24.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            kAccountDeleteCancelText,
            style: theme.bodyMedium
                .override(color: theme.secondaryText, letterSpacing: 0.0),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(
            kAccountDeleteConfirmText,
            style: theme.titleSmall
                .override(color: theme.error, letterSpacing: 0.0),
          ),
        ),
      ],
    );
  }
}
