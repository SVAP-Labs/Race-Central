// App update flow (task AU1, 2026-12-10).
//
// Firestore `app_version` decides WHETHER to update (see app_update_policy):
//   min_required_version -> FORCED (user 2026-12-19): a blocking "Update
//     Required" dialog (never dismissible). On Android it opens Google Play's
//     half-screen "flexible" sheet; while Play downloads, the dialog shows
//     "Downloading update", then "Update ready" with only "Restart now" (Play
//     installs and restarts the app). Closing Play's sheet leaves the blocking
//     dialog; "Update Now" opens the sheet again. Fallbacks: Play's full-screen
//     update if Play refuses flexible, else the Play Store page.
//   latest_version -> OPTIONAL: Android uses Play's "flexible" update (Play's
//     own sheet, download in the background, then a "Restart to update"
//     prompt). Not shown on web. At most once per 12 h per version.
// iOS (no Apple update API; usual iOS practice, 2026-12-19): native-style
//   alert ("Not Now" / "Update"; forced = "Update Now" only) that opens the
//   App Store. The live App Store version comes from Apple's public lookup
//   API, so iOS only asks for a version the App Store already offers
//   (decideIosUpdateLevel); its link is used, else Firestore ios_store_url.
// The check runs on the splash screen (forceUpdateCheck) and again whenever
// the app returns to the foreground or has been open for a while
// (AppUpdateWatcher, mobile only, at most every 5 min).
//
// Every failure (no network, no config, app not installed from Play, Play
// services missing) fails OPEN: the user is never locked out by an error.
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoAlertDialog, CupertinoDialogAction, showCupertinoDialog;
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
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
const kForceDownloadingTitle = 'Downloading update';
const kForceDownloadingMessage =
    'Please wait while the new version downloads. You can restart Race Central '
    'as soon as it is ready.';
// iOS alert wording (usual iOS convention).
const kIosLaterButton = 'Not Now';
// App Store storefront used for the version lookup (the app is listed in India).
const kAppStoreCountry = 'in';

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
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;
    final cfg = await _loadConfig();
    if (cfg == null) {
      return 'none';
    }

    final AppUpdateLevel level;
    var iosStoreUrl = cfg.iosStoreUrl;
    if (_isIOSApp) {
      final listing = await _appStoreListing(packageInfo.packageName);
      if (listing != null && listing.url.isNotEmpty) {
        iosStoreUrl = listing.url;
      }
      level = decideIosUpdateLevel(currentVersion, cfg, listing?.version);
    } else {
      level = decideUpdateLevel(currentVersion, cfg);
    }
    final storeUrl = _isIOSApp ? iosStoreUrl : cfg.androidStoreUrl;

    switch (level) {
      case AppUpdateLevel.force:
        // Android: the blocking dialog opens Play's half-sheet (flexible)
        // update itself. Without Play and without a store URL the dialog would
        // have no working exit, so fail open rather than lock the user out.
        final playCanUpdate = _playOffersUpdate(await _playUpdateInfo());
        if ((storeUrl.isEmpty && !playCanUpdate) || !context.mounted) {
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
            () => _handleOptionalUpdate(cfg, storeUrl),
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

// ------------------------------------------------------------------ App Store

/// The live App Store version + link for [bundleId] from Apple's public
/// lookup API; null on any failure (offline, not listed yet).
Future<AppStoreListing?> _appStoreListing(String bundleId) async {
  try {
    final uri = Uri.https('itunes.apple.com', '/lookup', {
      'bundleId': bundleId,
      'country': kAppStoreCountry,
      // Apple caches lookups; a changing value asks for a fresh answer.
      't': DateTime.now().millisecondsSinceEpoch.toString(),
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      return null;
    }
    final json = jsonDecode(res.body);
    return json is Map<String, dynamic>
        ? AppStoreListing.fromLookup(json)
        : null;
  } catch (_) {
    return null;
  }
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

/// True when Play can deliver an update to this install now (offered, or a
/// download already running / finished).
bool _playOffersUpdate(AppUpdateInfo? info) =>
    info != null &&
    (info.updateAvailability == UpdateAvailability.updateAvailable ||
        info.updateAvailability ==
            UpdateAvailability.developerTriggeredUpdateInProgress ||
        info.installStatus == InstallStatus.pending ||
        info.installStatus == InstallStatus.downloading ||
        info.installStatus == InstallStatus.downloaded);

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

Future<void> _handleOptionalUpdate(
  AppUpdateConfig cfg,
  String storeUrl,
) async {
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
) {
  if (_isIOSApp) {
    return showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => WebViewAware(
        child: PopScope(
          canPop: false,
          child: _iosAlert(
            dialogContext,
            title: kForceUpdateTitle,
            message: message,
            confirmText: kForceUpdateButton,
            onConfirm: () => _openStore(storeUrl),
          ),
        ),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    barrierDismissible: false, // user cannot tap outside to close
    builder: (_) => WebViewAware(
      child: PopScope(
        canPop: false, // block Android back button
        child: _AndroidForceUpdateDialog(message: message, storeUrl: storeUrl),
      ),
    ),
  );
}

enum _ForceStage { required, downloading, ready }

/// Android forced update: opens Play's half-screen sheet on its own, follows
/// the download, then offers only "Restart now". Never pops (see above).
class _AndroidForceUpdateDialog extends StatefulWidget {
  const _AndroidForceUpdateDialog({
    required this.message,
    required this.storeUrl,
  });

  final String message;
  final String storeUrl;

  @override
  State<_AndroidForceUpdateDialog> createState() =>
      _AndroidForceUpdateDialogState();
}

class _AndroidForceUpdateDialogState extends State<_AndroidForceUpdateDialog> {
  _ForceStage _stage = _ForceStage.required;
  bool _busy = false;
  StreamSubscription<InstallStatus>? _installSub;

  @override
  void initState() {
    super.initState();
    _installSub = InAppUpdate.installUpdateListener.listen(
      _onInstallStatus,
      onError: (_) {},
    );
    // Open Play's sheet straight away, like other apps do.
    WidgetsBinding.instance.addPostFrameCallback((_) => _startUpdate());
  }

  @override
  void dispose() {
    _installSub?.cancel();
    super.dispose();
  }

  void _setStage(_ForceStage stage) {
    if (mounted && _stage != stage) {
      setState(() => _stage = stage);
    }
  }

  void _onInstallStatus(InstallStatus status) {
    switch (status) {
      case InstallStatus.pending:
      case InstallStatus.downloading:
        _setStage(_ForceStage.downloading);
      case InstallStatus.downloaded:
        _setStage(_ForceStage.ready);
      case InstallStatus.failed:
      case InstallStatus.canceled:
        _setStage(_ForceStage.required);
      default:
        break;
    }
  }

  /// Play's half sheet (flexible); else Play's full-screen update; else the
  /// store page. Every failure leaves the blocking dialog in place.
  Future<void> _startUpdate() async {
    if (_busy) {
      return;
    }
    _busy = true;
    try {
      final info = await _playUpdateInfo();
      if (info?.installStatus == InstallStatus.downloaded) {
        _setStage(_ForceStage.ready);
        return;
      }
      if (info?.installStatus == InstallStatus.downloading ||
          info?.installStatus == InstallStatus.pending) {
        _setStage(_ForceStage.downloading);
        return;
      }
      if (info != null &&
          info.updateAvailability == UpdateAvailability.updateAvailable &&
          info.flexibleUpdateAllowed) {
        _flexibleRunning = true;
        try {
          // Completes when the download is finished, or the sheet is closed.
          final result = await InAppUpdate.startFlexibleUpdate();
          _setStage(result == AppUpdateResult.success
              ? _ForceStage.ready
              : _ForceStage.required);
        } catch (_) {
          _setStage(_ForceStage.required);
        } finally {
          _flexibleRunning = false;
        }
        return;
      }
      if (await _tryPlayImmediateUpdate()) {
        return;
      }
      if (widget.storeUrl.isNotEmpty) {
        await _openStore(widget.storeUrl);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _restart() async {
    try {
      // Play installs the update and restarts the app.
      await InAppUpdate.completeFlexibleUpdate();
    } catch (_) {
      _setStage(_ForceStage.required);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final (title, message) = switch (_stage) {
      _ForceStage.required => (kForceUpdateTitle, widget.message),
      _ForceStage.downloading => (
          kForceDownloadingTitle,
          kForceDownloadingMessage
        ),
      _ForceStage.ready => (kRestartUpdateTitle, kRestartUpdateMessage),
    };
    return AlertDialog(
      backgroundColor: theme.secondaryBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      icon:
          Icon(Icons.system_update_rounded, color: theme.tertiary, size: 40.0),
      title: Text(
        title,
        style: theme.titleMedium.override(letterSpacing: 0.0),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            style: theme.bodyMedium.override(letterSpacing: 0.0),
          ),
          if (_stage == _ForceStage.downloading)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: LinearProgressIndicator(
                color: theme.tertiary,
                backgroundColor: theme.alternate,
              ),
            ),
        ],
      ),
      actions: [
        if (_stage != _ForceStage.downloading)
          TextButton(
            onPressed: _stage == _ForceStage.ready ? _restart : _startUpdate,
            child: Text(
              _stage == _ForceStage.ready
                  ? kRestartUpdateButton
                  : kForceUpdateButton,
              style: theme.titleSmall
                  .override(color: theme.tertiary, letterSpacing: 0.0),
            ),
          ),
      ],
    );
  }
}

/// Native-style iOS alert: optional "Not Now" + bold confirm action. Without
/// [laterText] it has the confirm action only (forced update).
Widget _iosAlert(
  BuildContext dialogContext, {
  required String title,
  required String message,
  required String confirmText,
  required VoidCallback onConfirm,
  String? laterText,
  VoidCallback? onLater,
}) {
  final theme = FlutterFlowTheme.of(dialogContext);
  return CupertinoAlertDialog(
    title: Text(title),
    content: Padding(
      padding: const EdgeInsets.only(top: 4.0),
      child: Text(message),
    ),
    actions: [
      if (laterText != null)
        CupertinoDialogAction(
          onPressed: onLater,
          textStyle: TextStyle(color: theme.secondaryText),
          child: Text(laterText),
        ),
      CupertinoDialogAction(
        isDefaultAction: true,
        onPressed: onConfirm,
        textStyle: TextStyle(color: theme.tertiary),
        child: Text(confirmText),
      ),
    ],
  );
}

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
}) {
  if (_isIOSApp) {
    return showCupertinoDialog<bool>(
      context: context,
      builder: (dialogContext) => _iosAlert(
        dialogContext,
        title: title,
        message: message,
        confirmText: confirmText,
        onConfirm: () => Navigator.pop(dialogContext, true),
        laterText: kIosLaterButton,
        onLater: () => Navigator.pop(dialogContext, false),
      ),
    );
  }
  return showDialog<bool>(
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
}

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
