import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:race_central/flutter_flow/permissions_util.dart';

void main() {
  group('shouldAskPhotoAccess (iOS-only Photos prompt)', () {
    test('iOS, not asked yet -> ask', () {
      expect(
        shouldAskPhotoAccess(
            isWeb: false,
            platform: TargetPlatform.iOS,
            status: PermissionStatus.denied),
        isTrue,
      );
    });

    test('iOS, already answered -> do not ask again', () {
      for (final s in [
        PermissionStatus.granted,
        PermissionStatus.limited,
        PermissionStatus.permanentlyDenied,
        PermissionStatus.restricted,
      ]) {
        expect(
          shouldAskPhotoAccess(
              isWeb: false, platform: TargetPlatform.iOS, status: s),
          isFalse,
          reason: '$s',
        );
      }
    });

    test('Android and web never ask', () {
      expect(
        shouldAskPhotoAccess(
            isWeb: false,
            platform: TargetPlatform.android,
            status: PermissionStatus.denied),
        isFalse,
      );
      expect(
        shouldAskPhotoAccess(
            isWeb: true,
            platform: TargetPlatform.iOS,
            status: PermissionStatus.denied),
        isFalse,
      );
    });
  });
}
