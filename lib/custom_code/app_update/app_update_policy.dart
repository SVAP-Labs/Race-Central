/// Pure rules for the app-update flow (no Flutter, no Firebase, no Play).
///
/// Firestore `app_version` decides WHETHER an update is needed
/// (`min_required_version` = forced, `latest_version` = optional). Google Play
/// (Android) only decides HOW it is installed. So a release is never pushed to
/// users until the Firestore numbers are raised by hand.
library;

/// What the installed app must do about updating.
enum AppUpdateLevel { none, optional, force }

/// The update settings read from the Firestore `app_version` doc.
class AppUpdateConfig {
  const AppUpdateConfig({
    required this.minRequiredVersion,
    required this.latestVersion,
    required this.updateMessage,
    required this.androidStoreUrl,
    required this.iosStoreUrl,
  });

  static const defaultUpdateMessage = 'A new version is required to continue.';

  final String minRequiredVersion;
  final String latestVersion;
  final String updateMessage;
  final String androidStoreUrl;
  final String iosStoreUrl;

  /// Reads the doc map. Missing or non-string fields fall back to the same
  /// defaults the check has always used ("0.0.0", default message, no URL).
  factory AppUpdateConfig.fromData(Map<String, dynamic> data) {
    String str(String key, String fallback) {
      final v = data[key];
      return v is String ? v : fallback;
    }

    return AppUpdateConfig(
      minRequiredVersion: str('min_required_version', '0.0.0'),
      latestVersion: str('latest_version', '0.0.0'),
      updateMessage: str('update_message', defaultUpdateMessage),
      androidStoreUrl: str('android_store_url', ''),
      iosStoreUrl: str('ios_store_url', ''),
    );
  }

  String storeUrlFor({required bool isIOS}) =>
      isIOS ? iosStoreUrl : androidStoreUrl;
}

/// True if [current] is older than [other]. Dot-separated numeric versions,
/// e.g. "1.2.0" vs "1.3.0"; missing parts count as 0 ("1.2" == "1.2.0"),
/// non-digits inside a part are ignored ("1.0.4-beta" -> 1.0.4).
bool isVersionOlder(String current, String other) {
  final c = parseVersion(current);
  final m = parseVersion(other);
  final len = c.length > m.length ? c.length : m.length;
  for (var i = 0; i < len; i++) {
    final cv = i < c.length ? c[i] : 0;
    final mv = i < m.length ? m[i] : 0;
    if (cv < mv) return true;
    if (cv > mv) return false;
  }
  return false; // equal -> not older
}

List<int> parseVersion(String v) => v
    .split('.')
    .map((s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
    .toList();

/// Forced beats optional; equal or newer is none.
AppUpdateLevel decideUpdateLevel(String currentVersion, AppUpdateConfig cfg) {
  if (isVersionOlder(currentVersion, cfg.minRequiredVersion)) {
    return AppUpdateLevel.force;
  }
  if (isVersionOlder(currentVersion, cfg.latestVersion)) {
    return AppUpdateLevel.optional;
  }
  return AppUpdateLevel.none;
}

/// How often the check runs again when the app comes back to the foreground.
const kResumeCheckInterval = Duration(minutes: 5);

/// How long a dismissed optional prompt stays quiet for the same version.
const kOptionalPromptQuietPeriod = Duration(hours: 12);

/// True when enough time has passed since the last check (or none ran yet).
bool shouldCheckOnResume(
  DateTime? lastCheck,
  DateTime now, {
  Duration interval = kResumeCheckInterval,
}) =>
    lastCheck == null || now.difference(lastCheck) >= interval;

/// True when the optional prompt for [latestVersion] may be shown: never shown
/// yet, shown for an older latest version, or quiet period over.
bool shouldPromptOptional({
  required String latestVersion,
  required String? lastPromptedVersion,
  required DateTime? lastPromptAt,
  required DateTime now,
  Duration quietPeriod = kOptionalPromptQuietPeriod,
}) {
  if (lastPromptAt == null || lastPromptedVersion != latestVersion) {
    return true;
  }
  return now.difference(lastPromptAt) >= quietPeriod;
}

// ------------------------------------------------------------------ App Store

/// The live App Store listing, from Apple's public lookup API
/// (`https://itunes.apple.com/lookup?bundleId=...`).
class AppStoreListing {
  const AppStoreListing({required this.version, required this.url});

  final String version;
  final String url;

  /// Parses the lookup JSON; null when the app isn't in that store (yet).
  static AppStoreListing? fromLookup(Map<String, dynamic> json) {
    final results = json['results'];
    if (results is! List || results.isEmpty || results.first is! Map) {
      return null;
    }
    final first = results.first as Map;
    final version = first['version'];
    if (version is! String || version.isEmpty) {
      return null;
    }
    final url = first['trackViewUrl'];
    return AppStoreListing(version: version, url: url is String ? url : '');
  }
}

/// iOS rule (usual iOS practice): only ask for an update the App Store
/// actually offers, so iOS users are never sent to a version Apple hasn't
/// approved yet (Play and App Store go live at different times).
/// - App Store unknown (offline, not listed) -> none (fail open).
/// - Firestore says force and the store has min_required_version -> force.
/// - Otherwise, if the store has a newer version than installed -> optional.
AppUpdateLevel decideIosUpdateLevel(
  String currentVersion,
  AppUpdateConfig cfg,
  String? storeVersion,
) {
  if (storeVersion == null) {
    return AppUpdateLevel.none;
  }
  final level = decideUpdateLevel(currentVersion, cfg);
  if (level == AppUpdateLevel.none) {
    return AppUpdateLevel.none;
  }
  if (level == AppUpdateLevel.force &&
      !isVersionOlder(storeVersion, cfg.minRequiredVersion)) {
    return AppUpdateLevel.force;
  }
  return isVersionOlder(currentVersion, storeVersion)
      ? AppUpdateLevel.optional
      : AppUpdateLevel.none;
}
