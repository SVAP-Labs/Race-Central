import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:mime_type/mime_type.dart';

Future<String?> uploadData(String path, Uint8List data) async {
  final storageRef = FirebaseStorage.instance.ref().child(path);
  final metadata = SettableMetadata(contentType: mime(path));
  final result = await storageRef.putData(data, metadata);
  return result.state == TaskState.success ? result.ref.getDownloadURL() : null;
}

/// How long a signature upload may take before it is given up (user
/// 2026-12-19: signatures sometimes did not save on a weak network; Firebase
/// would otherwise keep retrying for up to 10 minutes).
const kSignatureUploadTimeout = Duration(seconds: 30);

/// Like [uploadData], but never throws: on a network error or after
/// [timeout] the upload is cancelled and null is returned, so the caller can
/// keep the drawing and let the user try again.
Future<String?> uploadDataOrNull(
  String path,
  Uint8List data, {
  Duration timeout = kSignatureUploadTimeout,
}) async {
  UploadTask? task;
  try {
    final storageRef = FirebaseStorage.instance.ref().child(path);
    task = storageRef.putData(data, SettableMetadata(contentType: mime(path)));
    final result = await task.timeout(timeout);
    if (result.state != TaskState.success) {
      return null;
    }
    return await result.ref.getDownloadURL().timeout(timeout);
  } catch (_) {
    try {
      await task?.cancel();
    } catch (_) {}
    return null;
  }
}
