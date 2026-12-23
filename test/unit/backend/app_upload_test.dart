// UP1 (2026-12-23): shared upload service. No backend: Firebase/Supabase
// upload functions are replaced by fakes passed to the targets.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/backend/app_upload.dart';
import 'package:race_central/flutter_flow/upload_data.dart';
import 'package:race_central/flutter_flow/uploaded_file.dart';

SelectedFile _file(String path, {String original = 'photo.jpg'}) =>
    SelectedFile(
      storagePath: path,
      bytes: Uint8List.fromList([1, 2, 3]),
      originalFilename: original,
      dimensions: const MediaDimensions(height: 10, width: 20),
    );

class _FakeTarget extends UploadTarget {
  _FakeTarget(this.result, {this.folder});
  final Object? result; // String url, null, or an exception to throw
  @override
  final String? folder;
  final uploaded = <SelectedFile>[];

  @override
  Future<String?> upload(SelectedFile file) async {
    uploaded.add(file);
    final r = result;
    if (r is Exception) throw r;
    return r as String?;
  }
}

void main() {
  group('isAllowedMediaFormat (today\'s validateFileFormat rule)', () {
    test('png, jpeg, gif and mp4 pass', () {
      for (final p in ['a/1.png', 'a/1.jpg', 'a/1.jpeg', 'a/1.gif', 'a/1.mp4']) {
        expect(isAllowedMediaFormat(p), isTrue, reason: p);
      }
    });
    test('webp, heic and pdf are refused (quirk kept)', () {
      for (final p in ['a/1.webp', 'a/1.heic', 'a/1.pdf']) {
        expect(isAllowedMediaFormat(p), isFalse, reason: p);
      }
    });
    test('message text is the old SnackBar text', () {
      expect(invalidFileFormatMessage('a/1.webp'),
          'Invalid file format: image/webp');
    });
    test('allowedFormats is unchanged', () {
      expect(allowedFormats,
          {'image/png', 'image/jpeg', 'video/mp4', 'image/gif'});
    });
  });

  group('targets', () {
    test('Firebase target: default folder, passes storage path + bytes',
        () async {
      String? gotPath;
      Uint8List? gotBytes;
      final target = FirebaseUploadTarget(uploadFn: (path, data) async {
        gotPath = path;
        gotBytes = data;
        return 'https://fb/url';
      });
      expect(target.folder, isNull);
      final url = await target.upload(_file('users/u/uploads/1.jpg'));
      expect(url, 'https://fb/url');
      expect(gotPath, 'users/u/uploads/1.jpg');
      expect(gotBytes, [1, 2, 3]);
    });

    test('Supabase target: bucket + file passed unchanged', () async {
      String? gotBucket;
      SelectedFile? gotFile;
      final target = SupabaseUploadTarget(
        bucket: 'iame_bucket',
        folder: 'iame_bucket/entry_documents',
        uploadFn: ({required bucketName, required selectedFile}) async {
          gotBucket = bucketName;
          gotFile = selectedFile;
          return 'https://sb/url';
        },
      );
      final f = _file('iame_bucket/entry_documents/1.jpg');
      expect(await target.upload(f), 'https://sb/url');
      expect(gotBucket, 'iame_bucket');
      expect(gotFile, same(f));
      expect(target.folder, 'iame_bucket/entry_documents');
    });
  });

  group('uploadAppFile', () {
    test('url -> ok', () async {
      final r = await uploadAppFile(_file('x/1.jpg'), _FakeTarget('u'));
      expect(r.isOk, isTrue);
      expect(r.url, 'u');
      expect(r.threw, isFalse);
    });
    test('null -> failed, not threw', () async {
      final r = await uploadAppFile(_file('x/1.jpg'), _FakeTarget(null));
      expect(r.isOk, isFalse);
      expect(r.threw, isFalse);
    });
    test('exception -> threw, never rethrown', () async {
      final r = await uploadAppFile(
          _file('x/1.jpg'), _FakeTarget(Exception('network')));
      expect(r.isOk, isFalse);
      expect(r.threw, isTrue);
    });
  });

  group('uploadKeptFile (engine seal, deferred)', () {
    test('re-paths into the target folder with the kept extension', () async {
      final target = _FakeTarget('https://seal', folder: 'seals');
      final kept = FFUploadedFile(
        name: '1700000000000000.jpg',
        bytes: Uint8List.fromList([9]),
        originalFilename: 'image_picker_x.jpg',
      );
      final r = await uploadKeptFile(kept, target);
      expect(r.url, 'https://seal');
      expect(target.uploaded.single.storagePath,
          matches(RegExp(r'^seals/\d+\.jpg$')));
      expect(target.uploaded.single.bytes, [9]);
    });
    test('missing bytes -> threw (today: exception aborts Seal)', () async {
      final r = await uploadKeptFile(
        FFUploadedFile(name: '1.jpg'),
        _FakeTarget('u', folder: 'seals'),
      );
      expect(r.threw, isTrue);
    });
  });

  test('uploadedFileFromSelected copies what the spots copy today', () {
    final f = uploadedFileFromSelected(_file('users/u/uploads/123.jpg'));
    expect(f.name, '123.jpg');
    expect(f.bytes, [1, 2, 3]);
    expect(f.height, 10);
    expect(f.width, 20);
    expect(f.originalFilename, 'photo.jpg');
  });

  test('hasUploadValue', () {
    expect(hasUploadValue(null, const {''}), isFalse);
    expect(hasUploadValue('', const {''}), isFalse);
    expect(hasUploadValue('NA', const {''}), isTrue);
    expect(hasUploadValue('NA', const {'', 'NA'}), isFalse);
    expect(hasUploadValue('https://x', const {'', 'NA'}), isTrue);
  });
}
