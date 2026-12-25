import '/auth/account_delete_flow.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/authentication/support_alert/support_alert_widget.dart';
import '/backend/push/push_notifications.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import '/pages/user_pages/unsaved_changes.dart' show hasPageBelow;
import 'package:flutter/material.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'profile_view.dart';
import 'user_profile_page_model.dart';
export 'user_profile_page_model.dart';

/// Profile of the signed-in driver or scrutineer. The look is [ProfileView];
/// this page holds the user data and the actions.
class UserProfilePageWidget extends StatefulWidget {
  const UserProfilePageWidget({super.key});

  static String routeName = 'userProfilePage';
  static String routePath = '/user-profile-page';

  @override
  State<UserProfilePageWidget> createState() => _UserProfilePageWidgetState();
}

class _UserProfilePageWidgetState extends State<UserProfilePageWidget> {
  late UserProfilePageModel _model;

  /// Busy guard: a double tap must not run the account delete twice.
  bool _deletingAccount = false;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => UserProfilePageModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Header arrow and system back: scrutineers go to their landing page.
  void _back() {
    if (currentUserDocument?.role != UserRole.Driver) {
      context.goNamed(ScruitneerLandingWidget.routeName);
    } else {
      context.safePop();
    }
  }

  Future<void> _showSupport() => showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          elevation: 0,
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          alignment: AlignmentDirectional(0.0, 0.0)
              .resolve(Directionality.of(context)),
          child: WebViewAware(
            child: Container(
              height: MediaQuery.sizeOf(context).height * 0.3,
              width: MediaQuery.sizeOf(context).width * 0.8,
              child: SupportAlertWidget(),
            ),
          ),
        ),
      );

  Future<void> _logOut() async {
    GoRouter.of(context).prepareAuthEvent();
    await authManager.signOut();
    GoRouter.of(context).clearRedirectLocation();

    context.goNamedAuth(Auth2LoginWidget.routeName, context.mounted);
  }

  Future<void> _deleteAccount() async {
    if (_deletingAccount) {
      return;
    }
    _deletingAccount = true;
    try {
      // Shared Delete Account flow (A3): confirm, delete, re-authenticate with
      // the password if needed.
      await runAccountDeleteFlow(context);
    } finally {
      _deletingAccount = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        AuthUserStreamWidget(
          builder: (context) => ProfileView(
            name: currentUserDisplayName,
            email: currentUserEmail,
            photoUrl: currentUserPhoto,
            // Notifications on/off (drivers, phones only; 2026-12-25).
            showNotifications:
                pushSupported && currentUserDocument?.role == UserRole.Driver,
            onBack: _back,
            onEditProfile: () =>
                context.pushNamed(Auth2EditProfileWidget.routeName),
            onSupport: _showSupport,
            onPrivacyPolicy: () =>
                launchURL('https://ranbolt.com/RaceCentral_PrivacyPolicy'),
            onLogOut: _logOut,
            onDeleteAccount: _deleteAccount,
          ),
        ),
        custom_widgets.BackButtonOverrider(
          width: 1.0,
          height: 1.0,
          // A driver with a page below pops normally (the arrow's safePop goes
          // through without calling onBack again, which used to pop twice).
          // Otherwise onBack runs.
          canPop: currentUserDocument?.role == UserRole.Driver &&
              hasPageBelow(context),
          onBack: () async => _back(),
        ),
      ],
    );
  }
}
