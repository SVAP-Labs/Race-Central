// Shared upload plumbing for `AppFileUpload` (UP1, 2026-12-23).
//
// Pure rules + thin wrappers around the existing helpers, so each live upload
// spot can be reproduced exactly (see `.claude/memory/up1-upload-inventory.md`):
// - picking still goes through `lib/flutter_flow/upload_data.dart`
//   (`selectMedia` / `selectFiles`), see `DeviceFilePicker` in
//   `lib/components/app_file_upload.dart`;
// - Firebase uploads still call `uploadData` (path built at pick time:
//   `users/{uid}/uploads/{microseconds}.{ext}`);
// - Supabase uploads still call `uploadSupabaseStorageFile` (object path =
//   `<folder>/{microseconds}.{ext}`, built at pick time from the folder).
//
// Nothing here talks to a backend by itself; tests pass fake upload functions.

import 'package:flutter/foundation.dart';
import 'package:mime_type/mime_type.dart';

import '/backend/firebase_storage/storage.dart' as firebase_storage;
import '/backend/supabase/storage/storage.dart' as supabase_storage;
import '/flutter_flow/upload_data.dart';
import '/flutter_flow/uploaded_file.dart';

/// What the spot stores; picks the preview (image thumb or PDF tile).
enum AppFileKind { image, pdf, imageOrPdf }

/// Where the file comes from.
enum AppPickSource {
  /// Photo gallery through image_picker on every platform
  /// (`selectMedia(mediaSource: MediaSource.photoGallery)`).
  gallery,

  /// "Choose source" sheet: Gallery + Camera on Android/iOS, Gallery only on
  /// web (same choices as `selectMediaWithSourceBottomSheet(allowPhoto: true)`).
  galleryOrCamera,

  /// File picker (`selectFiles`) limited to [AppPickRules.allowedExtensions].
  files,
}

/// Permission asked on iOS before the picker opens, as some spots do today
/// (`if (isiOS) await requestPermission(...)`). The gallery picker also runs
/// `requestPhotoAccessBeforeGalleryOnIOS` itself (inside `selectMedia`).
enum AppIosPrePermission { none, photos, camera }

/// Pick rules of one spot. Values are passed unchanged to the existing pickers.
@immutable
class AppPickRules {
  const AppPickRules({
    required this.source,
    this.maxWidth,
    this.maxHeight,
    this.imageQuality,
    this.includeDimensions = false,
    this.allowedExtensions,
    this.checkMediaFormat = false,
    this.iosPrePermission = AppIosPrePermission.none,
  });

  final AppPickSource source;
  final double? maxWidth;
  final double? maxHeight;
  final int? imageQuality;
  final bool includeDimensions;

  /// Only for [AppPickSource.files] (`selectFiles(allowedExtensions:)`).
  final List<String>? allowedExtensions;

  /// Run today's `validateFileFormat` rule (MIME of the storage path must be in
  /// `allowedFormats`: png, jpeg, gif, mp4) before uploading.
  final bool checkMediaFormat;

  final AppIosPrePermission iosPrePermission;
}

/// Today's `validateFileFormat` rule without the SnackBar:
/// `allowedFormats.contains(mime(path))` (png/jpeg/gif/mp4 — webp/heic are
/// rejected; kept as is, UP1 quirk 1).
bool isAllowedMediaFormat(String storagePath) =>
    allowedFormats.contains(mime(storagePath));

/// Message text of today's `validateFileFormat` refusal.
String invalidFileFormatMessage(String storagePath) =>
    'Invalid file format: ${mime(storagePath)}';

/// Where a picked file is uploaded.
abstract class UploadTarget {
  const UploadTarget();

  /// Folder handed to the picker as `storageFolderPath` (the picker builds the
  /// object path `<folder>/{microseconds}.{ext}`). Null = Firebase default
  /// `users/{uid}/uploads`.
  String? get folder;

  /// Uploads [file] to `file.storagePath`; returns the URL, or null when the
  /// backend reports no success. May throw (network errors).
  Future<String?> upload(SelectedFile file);
}

typedef FirebaseUploadFn = Future<String?> Function(String path, Uint8List data);

typedef SupabaseUploadFn = Future<String> Function({
  required String bucketName,
  required SelectedFile selectedFile,
});

/// Firebase Storage via the existing `uploadData` (download URL, or null when
/// the task did not succeed).
class FirebaseUploadTarget extends UploadTarget {
  const FirebaseUploadTarget({this.uploadFn = firebase_storage.uploadData});

  final FirebaseUploadFn uploadFn;

  @override
  String? get folder => null;

  @override
  Future<String?> upload(SelectedFile file) =>
      uploadFn(file.storagePath, file.bytes);
}

/// Supabase Storage via the existing `uploadSupabaseStorageFile` (public URL;
/// throws on error). [folder] is used as-is inside [bucket] (IAME keeps its
/// repeated `iame_bucket/` prefix, UP1 quirk 6).
class SupabaseUploadTarget extends UploadTarget {
  const SupabaseUploadTarget({
    required this.bucket,
    required this.folder,
    this.uploadFn = supabase_storage.uploadSupabaseStorageFile,
  });

  final String bucket;

  @override
  final String folder;

  final SupabaseUploadFn uploadFn;

  @override
  Future<String?> upload(SelectedFile file) =>
      uploadFn(bucketName: bucket, selectedFile: file);
}

/// Outcome of one upload. Never thrown: [threw] tells a backend exception
/// apart from a plain "no URL" failure, because spots handle them differently
/// today.
@immutable
class AppUploadResult {
  const AppUploadResult.ok(String this.url) : error = null;
  const AppUploadResult.failed()
      : url = null,
        error = null;
  const AppUploadResult.threw(Object this.error) : url = null;

  final String? url;
  final Object? error;

  bool get isOk => url != null;
  bool get threw => error != null;
}

/// Uploads [file] to [target]; never throws.
Future<AppUploadResult> uploadAppFile(
  SelectedFile file,
  UploadTarget target,
) async {
  try {
    final url = await target.upload(file);
    return url == null
        ? const AppUploadResult.failed()
        : AppUploadResult.ok(url);
  } catch (e) {
    return AppUploadResult.threw(e);
  }
}

/// Deferred mode (engine seal, S1): the picked file was only kept in memory;
/// it gets a fresh object path in `target.folder` at save time
/// (`selectedFilesFromUploadedFiles`, as today) and is uploaded then. Never
/// throws.
Future<AppUploadResult> uploadKeptFile(
  FFUploadedFile file,
  UploadTarget target,
) async {
  try {
    final selected = selectedFilesFromUploadedFiles(
      [file],
      storageFolderPath: target.folder,
    ).first;
    return await uploadAppFile(selected, target);
  } catch (e) {
    return AppUploadResult.threw(e);
  }
}

/// The `FFUploadedFile` every spot builds from the picked file today.
FFUploadedFile uploadedFileFromSelected(SelectedFile m) => FFUploadedFile(
      name: m.storagePath.split('/').last,
      bytes: m.bytes,
      height: m.dimensions?.height,
      width: m.dimensions?.width,
      blurHash: m.blurHash,
      originalFilename: m.originalFilename,
    );

/// Whether [value] holds a file (not null and not one of [emptyValues], e.g.
/// '' or JK's 'NA').
bool hasUploadValue(String? value, Set<String> emptyValues) =>
    value != null && !emptyValues.contains(value);
