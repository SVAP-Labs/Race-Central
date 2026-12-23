import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';

import '/flutter_flow/flutter_flow_util.dart';

const kPermissionStateToBool = {
  PermissionStatus.granted: true,
  PermissionStatus.limited: true,
  PermissionStatus.denied: false,
  PermissionStatus.restricted: false,
  PermissionStatus.permanentlyDenied: false,
};

final cameraPermission = Permission.camera;
final photoLibraryPermission = Permission.photos;

Future<bool> getPermissionStatus(Permission setting) async {
  final status = await setting.status;
  return kPermissionStateToBool[status]!;
}

Future<void> requestPermission(Permission setting) async {
  if (setting == Permission.photos && isAndroid) {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    if (androidInfo.version.sdkInt <= 32) {
      await Permission.storage.request();
    } else {
      await Permission.photos.request();
    }
  }
  await setting.request();
}

/// Whether to show the iOS Photos permission prompt before the gallery opens.
/// iOS only (Android and web never ask), and only while the user has not
/// answered yet (`denied` on iOS means "not asked yet"; a refusal is
/// `permanentlyDenied`, and iOS will not show the prompt again).
@visibleForTesting
bool shouldAskPhotoAccess({
  required bool isWeb,
  required TargetPlatform platform,
  required PermissionStatus status,
}) =>
    !isWeb &&
    platform == TargetPlatform.iOS &&
    status == PermissionStatus.denied;

/// iOS only: asks for Photos access before the photo gallery opens (user
/// request 2026-12-04). The gallery opens whatever the answer is: the iOS
/// system picker works without full library access, so a "Don't Allow" never
/// blocks an upload. No-op on Android and web.
Future<void> requestPhotoAccessBeforeGalleryOnIOS() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
    return;
  }
  try {
    final status = await Permission.photos.status;
    if (shouldAskPhotoAccess(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
      status: status,
    )) {
      await Permission.photos.request();
    }
  } catch (_) {
    // Never block picking a photo because the permission plugin failed.
  }
}
