// App update flow (task AU1, 2026-12-10).
//
// Firestore `app_version` decides WHETHER to update (see app_update_policy):
//   min_required_version -> FORCED: Android first tries Google Play's
//     full-screen "immediate" update; if Play can't or the user backs out, the
//     blocking "Update Required" dialog stays (never dismissible).
//   latest_version -> OPTIONAL: Android uses Play's "flexible" update (Play's
//     own sheet, download in the background, then a "Restart to update"
//     prompt); iOS shows a dismissible dialog with the store link. Not shown
//     on web. At most once per 12 h per version.
// The check runs on the splash screen (forceUpdateCheck) and again whenever
// the app returns to the foreground or has been open for a while
// (AppUpdateWatcher, mobile only, at most every 5 min).
//
// Every failure (no network, no config, app not installed from Play, Play
// services missing) fails OPEN: the user is never locked out by an error.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webviewx_plus/webviewx_plus.dart';

import '/backend/review_demo.dart' show kAppConfigDocId;
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/nav/nav.dart' show appNavigatorKey;
import 'app_update_policy.dart';

const kForceUpdateTitle = 'Update Required';
const kForceUpdateButton = 'Update Now';
const kOptionalUpdateTitle = 'Update available';
const kOptionalUpdateMessage =
    'A new version of Race Central is available with the latest fixes and '
    'improvements.';
const kOptionalUpdateLater = 'Later';
const kOptionalUpdateButton = 'Update';
const kRestartUpdateTitle = 'Update ready';
const kRestartUpdateMessage =
    'The new version has been downloaded. Restart Race Central to finish '
    'updating.';
const kRestartUpdateButton = 'Restart now';

bool get _isAndroidApp =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get _isIOSApp => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

// Session state (process lifetime).
DateTime? _lastCheckAt;
bool _checkRunning = false;
bool _forceDialogOpen = false;
bool _flexibleRunning = false;
bool _restartPromptOpen = false;
bool _optionalDialogOpen = false;
String? _lastPromptedVersion;
DateTime? _lastPromptAt;

/// Runs the update check. Returns "force", "optional" or "none" (same values
/// as the original forceUpdateCheck). On "force" the returned future never
/// completes, so callers can't continue into the app.
///
/// [optionalPromptDelay]: the splash passes a delay so the optional prompt
/// opens on the page the splash routes to, not on the splash itself.
Future<String> runAppUpdateCheck(
  BuildContext context, {
  Duration optionalPromptDelay = Duration.zero,
}) async {
  if (_checkRunning || _forceDialogOpen) {
    return 'none';
  }
  _checkRunning = true;
  var forced = false;
  try {
    _lastCheckAt = DateTime.now();
    final currentVersion = (await PackageInfo.fromPlatform()).version;
    final cfg = await _loadConfig();
    if (cfg == null) {
      return 'none';
    }

    switch (decideUpdateLevel(currentVersion, cfg)) {
      case AppUpdateLevel.force:
        // Google Play's full-screen update; the app restarts when it is done.
        if (await _tryPlayImmediateUpdate()) {
          return 'force';
        }
        // Without a store URL the dialog would have no working exit, so fail
        // open rather than locking the user out of the app entirely.
        final storeUrl = cfg.storeUrlFor(isIOS: _isIOSApp);
        if (storeUrl.isEmpty || !context.mounted) {
          return 'none';
        }
        forced = true;
        _forceDialogOpen = true;
        await _showForceDialog(context, cfg.updateMessage, storeUrl);
        return 'force';

      case AppUpdateLevel.optional:
        if (!kIsWeb) {
          unawaited(Future.delayed(
            optionalPromptDelay,
            () => _handleOptionalUpdate(cfg),
          ));
        }
        return 'optional';

      case AppUpdateLevel.none:
        return 'none';
    }
  } catch (_) {
    // Fail open: never lock users out because of a network/config error.
    return 'none';
  } finally {
    if (!forced) {
      _checkRunning = false;
    }
  }
}

/// Same doc as before: the known id, else the first doc of `app_version`.
Future<AppUpdateConfig?> _loadConfig() async {
  final versions = FirebaseFirestore.instance.collection('app_version');
  final byId = await versions.doc(kAppConfigDocId).get();
  Map<String, dynamic>? data;
  if (byId.exists) {
    data = byId.data();
  } else {
    final first = await versions.limit(1).get();
    if (first.docs.isNotEmpty) data = first.docs.first.data();
  }
  return data == null ? null : AppUpdateConfig.fromData(data);
}

// ---------------------------------------------------------------- Google Play

/// Play's view of this install; null off Android or when Play can't answer
/// (sideloaded / debug build, no Play services, offline).
Future<AppUpdateInfo?> _playUpdateInfo() async {
  if (!_isAndroidApp) {
    return null;
  }
  try {
    return await InAppUpdate.checkForUpdate();
  } catch (_) {
    return null;
  }
}

/// True only when Play ran its immediate update (it restarts the app).
Future<bool> _tryPlayImmediateUpdate() async {
  final info = await _playUpdateInfo();
  if (info == null) {
    return false;
  }
  final resume = info.updateAvailability ==
      UpdateAvailability.developerTriggeredUpdateInProgress;
  final start = info.updateAvailability == UpdateAvailability.updateAvailable &&
      info.immediateUpdateAllowed;
  if (!resume && !start) {
    return false;
  }
  try {
    return await InAppUpdate.performImmediateUpdate() ==
        AppUpdateResult.success;
  } catch (_) {
    return false;
  }
}

Future<void> _handleOptionalUpdate(AppUpdateConfig cfg) async {
  try {
    final play = await _playUpdateInfo();
    // A background download finished earlier: only the restart is left.
    if (play?.installStatus == InstallStatus.downloaded) {
      await _showRestartPrompt();
      return;
    }
    if (_flexibleRunning ||
        _optionalDialogOpen ||
        !shouldPromptOptional(
          latestVersion: cfg.latestVersion,
          lastPromptedVersion: _lastPromptedVersion,
          lastPromptAt: _lastPromptAt,
          now: DateTime.now(),
        )) {
      return;
    }
    void markPrompted() {
      _lastPromptedVersion = cfg.latestVersion;
      _lastPromptAt = DateTime.now();
    }

    if (play != null &&
        play.updateAvailability == UpdateAvailability.updateAvailable &&
        play.flexibleUpdateAllowed) {
      // Play asks the user itself and downloads while the app stays usable;
      // the future completes once the download is finished.
      markPrompted();
      _flexibleRunning = true;
      try {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          await _showRestartPrompt();
        }
      } finally {
        _flexibleRunning = false;
      }
      return;
    }

    // iOS, or Play doesn't offer it yet: our dialog with the store link.
    final storeUrl = cfg.storeUrlFor(isIOS: _isIOSApp);
    final ctx = appNavigatorKey.currentContext;
    if (storeUrl.isEmpty || ctx == null || !ctx.mounted) {
      return;
    }
    _optionalDialogOpen = true;
    final bool? update;
    try {
      update = await _showChoiceDialog(
        ctx,
        title: kOptionalUpdateTitle,
        message: kOptionalUpdateMessage,
        confirmText: kOptionalUpdateButton,
      );
    } finally {
      _optionalDialogOpen = false;
    }
    // null = closed by navigation, not by the user: ask again next check.
    if (update == null) {
      return;
    }
    markPrompted();
    if (update) {
      await _openStore(storeUrl);
    }
  } catch (_) {
    // Optional: ignore every failure.
  }
}

Future<void> _openStore(String storeUrl) async {
  final uri = Uri.parse(storeUrl);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

// -------------------------------------------------------------------- Dialogs

/// Blocks by never completing: nothing pops it, the barrier is inert and the
/// back button is trapped. Do NOT add a "Later"/"Cancel" button or a
/// Navigator.pop here -- that would let callers fall through into the app and
/// silently downgrade a forced update to an optional one.
Future<void> _showForceDialog(
  BuildContext context,
  String message,
  String storeUrl,
) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false, // user cannot tap outside to close
      builder: (dialogContext) {
        final theme = FlutterFlowTheme.of(dialogContext);
        return WebViewAware(
          child: PopScope(
            canPop: false, // block Android back button
            child: AlertDialog(
              backgroundColor: theme.secondaryBackground,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.0)),
              icon: Icon(Icons.system_update_rounded,
                  color: theme.tertiary, size: 40.0),
              title: Text(
                kForceUpdateTitle,
                style: theme.titleMedium.override(letterSpacing: 0.0),
              ),
              content: Text(
                message,
                style: theme.bodyMedium.override(letterSpacing: 0.0),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    // Play's in-app update first; else the store page.
                    if (!await _tryPlayImmediateUpdate()) {
                      await _openStore(storeUrl);
                    }
                  },
                  child: Text(
                    kForceUpdateButton,
                    style: theme.titleSmall
                        .override(color: theme.tertiary, letterSpacing: 0.0),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

Future<void> _showRestartPrompt() async {
  final ctx = appNavigatorKey.currentContext;
  if (_restartPromptOpen || ctx == null || !ctx.mounted) {
    return;
  }
  _restartPromptOpen = true;
  try {
    final restart = await _showChoiceDialog(
      ctx,
      title: kRestartUpdateTitle,
      message: kRestartUpdateMessage,
      confirmText: kRestartUpdateButton,
    );
    if (restart == true) {
      await InAppUpdate.completeFlexibleUpdate();
    }
  } catch (_) {
    // Play will install it the next time the app is closed.
  } finally {
    _restartPromptOpen = false;
  }
}

/// true = confirm, false = "Later", null = closed without a choice.
Future<bool?> _showChoiceDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmText,
}) =>
    showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final theme = FlutterFlowTheme.of(dialogContext);
        return AlertDialog(
          backgroundColor: theme.secondaryBackground,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
          icon: Icon(Icons.system_update_rounded,
              color: theme.tertiary, size: 40.0),
          title: Text(
            title,
            style: theme.titleMedium.override(letterSpacing: 0.0),
          ),
          content: Text(
            message,
            style: theme.bodyMedium.override(letterSpacing: 0.0),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(
                kOptionalUpdateLater,
                style: theme.bodyMedium
                    .override(color: theme.secondaryText, letterSpacing: 0.0),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                confirmText,
                style: theme.titleSmall
                    .override(color: theme.tertiary, letterSpacing: 0.0),
              ),
            ),
          ],
        );
      },
    );

// -------------------------------------------------------------------- Watcher

/// Re-runs the check when the app comes back to the foreground, and every
/// 30 min while it stays open (an event-day phone may never be restarted).
/// Mobile only; throttled to one check per [kResumeCheckInterval].
class AppUpdateWatcher with WidgetsBindingObserver {
  AppUpdateWatcher._();

  static final instance = AppUpdateWatcher._();

  static const foregroundInterval = Duration(minutes: 30);

  bool _started = false;
  Timer? _timer;

  void start() {
    if (kIsWeb || _started) {
      return;
    }
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(foregroundInterval, (_) => checkNow());
  }

  void stop() {
    if (!_started) {
      return;
    }
    _started = false;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkNow();
    }
  }

  Future<void> checkNow() async {
    if (WidgetsBinding.instance.lifecycleState != null &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    if (!shouldCheckOnResume(_lastCheckAt, DateTime.now())) {
      return;
    }
    final ctx = appNavigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) {
      return;
    }
    await runAppUpdateCheck(ctx);
  }
}
