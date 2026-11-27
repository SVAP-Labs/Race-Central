import '/backend/schema/enums/enums.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'landing_splash_screen_widget.dart' show LandingSplashScreenWidget;
import 'package:flutter/material.dart';

/// Where the splash screen sends a signed-in user.
enum SplashDestination {
  driverEventHome,
  driverEventsList,
  scrutineerHome,
  sportingHome,
  createAccount,
  createProfile,
  signOut,
}

/// Pure routing decision of the splash screen, in the original order:
/// Driver with a date of birth → last chosen event (or the events list);
/// Scrutineer / Sporting → their home; no role → create account;
/// no date of birth → create profile; anything else → sign out.
SplashDestination splashDestination({
  required UserRole? role,
  required bool hasDateOfBirth,
  required bool hasChosenEvent,
}) {
  if (role == UserRole.Driver && hasDateOfBirth) {
    return hasChosenEvent
        ? SplashDestination.driverEventHome
        : SplashDestination.driverEventsList;
  }
  if (role == UserRole.Scruitneer) {
    return SplashDestination.scrutineerHome;
  }
  if (role == UserRole.Sporting) {
    return SplashDestination.sportingHome;
  }
  if (role == null) {
    return SplashDestination.createAccount;
  }
  if (!hasDateOfBirth) {
    return SplashDestination.createProfile;
  }
  return SplashDestination.signOut;
}

class LandingSplashScreenModel
    extends FlutterFlowModel<LandingSplashScreenWidget> {
  ///  Local state fields for this page.

  bool showRetry = false;

  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Custom Action - forceUpdateCheck] action in landingSplashScreen widget.
  String? updateStatus;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
