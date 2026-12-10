// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/app_update/app_update_flow.dart';

/// Checks the running app version against the Firestore `app_version` doc
/// and handles the update (Google Play in-app update on Android, store dialog
/// otherwise). The whole flow lives in `lib/custom_code/app_update/`.
///
/// Firestore layout (edit from the Firebase console anytime):
///   collection: app_version   <- doc 8MiwZ1QDmRuL2bwExTy0, else the first
///     min_required_version : "1.2.0"   (forced update, blocks the app)
///     latest_version       : "1.4.0"   (optional update prompt)
///     android_store_url    : "https://play.google.com/store/apps/details?id=..."
///     ios_store_url        : "https://apps.apple.com/app/id0000000000"
///     update_message       : "A new version is required to continue."
///
/// Returns:
///   "force"    -> a blocking update was shown (the future never completes)
///   "optional" -> an update exists but is not mandatory; its prompt opens
///                 shortly after, on the page the splash routes to
///   "none"     -> app is up to date (or the check failed: fail open)
Future<String> forceUpdateCheck(BuildContext context) => runAppUpdateCheck(
      context,
      optionalPromptDelay: const Duration(milliseconds: 1500),
    );
