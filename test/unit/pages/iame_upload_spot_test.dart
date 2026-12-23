// UP1 step 5 (2026-12-23): what the IAME entry form does with its upload spot
// I1 (payment screenshot, page 6) around the upload block itself. The first
// group was written BEFORE the switch to AppFileUpload and is unchanged after
// it: storage path, pick rules, both attachmentLink writes, the Submit gate's
// message + shake + order and the lock rules (user: no functional change, no
// path change). Source checks on whitespace-squashed code (the screen calls
// Supabase directly, so it can't be widget-tested without a backend).
// The later groups cover the approved I1 changes after the switch (ONE
// picture, Remove while editable, replace notice) with the real model and a
// host that wires AppFileUpload exactly like the page (pinned by source).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/backend/supabase/storage/storage.dart'
    as supabase_storage;
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';
import 'package:race_central/flutter_flow/flutter_flow_util.dart'
    show StatefulWidgetExtensions;
import 'package:race_central/flutter_flow/upload_data.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_registration/iame_registration_model.dart';

const _iame =
    'lib/pages/user_pages/iame_pages/iame_registration/iame_registration_widget.dart';
const _uploadData = 'lib/flutter_flow/upload_data.dart';

/// Source without whole-line `//` comments and with all whitespace removed.
String _squash(String path) => File(path)
    .readAsStringSync()
    .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '')
    .replaceAll(RegExp(r'\s+'), '');

int _count(String src, String needle) => needle.allMatches(src).length;

/// The write expression of Save and Submit: new upload, else the stored link
/// (never '' after Remove: the old link is written back).
const _attachmentWrite = "'attachmentLink':_model.uploadedFileUrl_uploadDataTrans"
    "!=''?_model.uploadedFileUrl_uploadDataTrans"
    ':iameRegistrationEventRegistrationsRow?.attachmentLink,';

void main() {
  final src = _squash(_iame);

  group('I1 kept identical (pinned before the switch)', () {
    test('storage: Supabase iame_bucket, folder iame_bucket/entry_documents',
        () {
      const s = kIamePaymentProofUpload;
      final t = s.target as SupabaseUploadTarget;
      expect(t.bucket, 'iame_bucket');
      // Bucket name repeated inside the object path (kept, quirk 6).
      expect(t.folder, 'iame_bucket/entry_documents');
      expect(t.uploadFn == supabase_storage.uploadSupabaseStorageFile, isTrue);
      expect(s.isDeferred, isFalse); // upload on pick
    });

    test('pick: gallery only, quality 53, no resize, format check', () {
      final p = kIamePaymentProofUpload.pick;
      expect(p.source, AppPickSource.gallery);
      expect(p.imageQuality, 53);
      expect(p.maxWidth, isNull);
      expect(p.maxHeight, isNull);
      expect(p.includeDimensions, isFalse);
      expect(p.checkMediaFormat, isTrue);
      expect(p.iosPrePermission, AppIosPrePermission.none);
    });

    test("texts: 'Select', Success!, Failed to upload data, exception silent",
        () {
      const s = kIamePaymentProofUpload;
      expect(s.buttonLabel, 'Select');
      expect(s.messages.success, 'Success!');
      expect(s.messages.failure, 'Failed to upload data');
      expect(s.messages.exceptionIsFailure, isFalse);
    });

    test('picker path rule: <prefix>/{microseconds}.{ext}', () {
      final up = _squash(_uploadData);
      expect(up, contains('finaltimestamp=DateTime.now().microsecondsSinceEpoch;'));
      expect(up, contains("return'\$pathPrefix/\$timestamp\$indexStr.\$ext';"));
      expect(up,
          contains('finalstoragePath=_getStoragePath(storageFolderPath,file.name,false);'));
    });

    test('Save and Submit write the same attachmentLink expression', () {
      expect(_count(src, _attachmentWrite), 2);
      expect(_count(src, "'attachmentLink':"), 2);
    });

    test('Save writes it only with mode + date (no proof check)', () {
      final save = src.indexOf(
          "'pending_submission',false,))FFButtonWidget(onPressed:()async{_model.normalizeTextCase();");
      expect(save, isNot(-1));
      final write = src.indexOf(_attachmentWrite, save);
      final body = src.substring(save, write);
      expect(body, isNot(contains('payment screenshot')));
      expect(body, isNot(contains('Pleaseuploadthepaymentscreenshot')));
      expect(body, contains('awaitEventRegistrationsTable().update(data:{'));
    });

    test('Submit: formKey3, proof (message + shake), mode/date/declaration, confirm',
        () {
      final form = src.indexOf(
          '_model.formKey3.currentState!.validate()){revealIameInvalidFields(context,_model.paymentFields);return;}');
      final gate = src.indexOf('if(_model.uploadedFileUrl_uploadDataTrans.isEmpty&&', form);
      final refusal = src.indexOf(
          "showAppMessage(context,'Pleaseuploadthepaymentscreenshotbeforesubmitting.');"
          'revealFirstProblem(_model.paymentProofShakeKey);return;}',
          gate);
      final mode = src.indexOf('(_model.checkboxValue==true)){', refusal);
      final confirm = src.indexOf("Text('Submityourentry?')", mode);
      final write = src.indexOf(_attachmentWrite, confirm);
      expect([form, gate, refusal, mode, confirm, write].every((i) => i > 0),
          isTrue);
      expect(form < gate && gate < refusal && refusal < mode, isTrue);
      expect(mode < confirm && confirm < write, isTrue);
      expect(_count(src, 'Pleaseuploadthepaymentscreenshotbeforesubmitting.'), 1);
    });

    test('lock: locked = status != pending_submission; Save/Submit pending only',
        () {
      expect(
          src,
          contains(
              'finallocked=iameFormLocked(iameRegistrationEventRegistrationsRow?.status);'));
      expect(
          src,
          contains(
              "if(valueOrDefault<bool>(iameRegistrationEventRegistrationsRow?.status=='pending_submission',false,))FFButtonWidget("));
      expect(
          src,
          contains(
              "}elseif(iameRegistrationEventRegistrationsRow?.status=='pending_submission'){returnFFButtonWidget("));
      expect(
          src,
          contains(
              'if(registrationFormRefused(iameRegistrationEventRegistrationsRow?.status)){_refuseEntry();'));
    });

    test('outer shake target kept once around the proof block', () {
      expect(_count(src, 'AppShakeTarget(key:_model.paymentProofShakeKey,'), 1);
    });
  });

  group('I1 on AppFileUpload (after the switch)', () {
    test('page wiring: preset, ONE picture, lock, upload + Remove handlers', () {
      const anchor = 'AppFileUpload(spec:kIamePaymentProofUpload,';
      expect(_count(src, anchor), 1);
      final at = src.indexOf(anchor);
      // Still inside the one outer shake target (no shakeKey passed).
      final shake = src.lastIndexOf('AppShakeTarget(key:_model.paymentProofShakeKey,', at);
      expect(shake, isNot(-1));
      expect(at - shake, lessThan(250));
      expect(src.substring(at), startsWith(_pageCall));
    });

    test("Submit gate counts the saved link as '' after Remove (gate only)", () {
      expect(
          src,
          contains('if(_model.uploadedFileUrl_uploadDataTrans.isEmpty&&'
              '_model.paymentProofStoredLink(iameRegistrationEventRegistrationsRow?.attachmentLink).isEmpty){'));
      // The write fallback does not look at Remove.
      expect(_count(src, 'paymentProofRemoved'), 1); // reset in onUploaded only
      expect(_count(src, 'paymentProofStoredLink('), 1);
    });

    test('the old inline block (two pictures, own picker) is gone', () {
      for (final old in [
        'selectMedia(',
        'uploadSupabaseStorageFiles(',
        'showUploadMessage(',
        'validateFileFormat(',
        'isDataUploading_uploadDataTrans',
        'Image.network(getCORSProxyUrl(iameRegistrationEventRegistrationsRow!.attachmentLink!',
      ]) {
        expect(src, isNot(contains(old)), reason: old);
      }
    });
  });

  group('IameRegistrationModel payment proof (Remove / ONE picture)', () {
    const stored = 'https://x/iame_bucket/iame_bucket/entry_documents/1.jpg';
    const fresh = 'https://x/iame_bucket/iame_bucket/entry_documents/2.jpg';

    test('shown: saved link, then the new upload; nothing after Remove', () {
      final m = IameRegistrationModel();
      expect(m.paymentProofRemoved, isFalse);
      expect(m.paymentProofShownUrl(stored), stored);
      expect(m.paymentProofShownUrl(null), '');
      m.uploadedFileUrl_uploadDataTrans = fresh;
      expect(m.paymentProofShownUrl(stored), fresh);
      m.removePaymentProof();
      expect(m.paymentProofShownUrl(stored), '');
      expect(m.uploadedFileUrl_uploadDataTrans, '');
      expect(m.uploadedLocalFile_uploadDataTrans.bytes, isEmpty);
      expect(m.paymentProofRemoved, isTrue);
    });

    test('Remove -> Save keeps the saved link (write fallback unchanged)', () {
      final m = IameRegistrationModel()..removePaymentProof();
      expect(_writtenLink(m, stored), stored);
    });

    test('Remove -> Submit refused until a new upload', () {
      final m = IameRegistrationModel()..removePaymentProof();
      expect(_submitGateRefuses(m, stored), isTrue);
      m.uploadedFileUrl_uploadDataTrans = fresh;
      m.paymentProofRemoved = false; // what onUploaded does
      expect(_submitGateRefuses(m, stored), isFalse);
      expect(_writtenLink(m, stored), fresh);
    });

    test('without Remove the gate is as before', () {
      final m = IameRegistrationModel();
      expect(_submitGateRefuses(m, stored), isFalse);
      expect(_submitGateRefuses(m, ''), isTrue);
      expect(_submitGateRefuses(m, null), isTrue);
    });
  });

  group('I1 host wired like the page', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(() {
      debugAppUploadNetworkImageBuilder =
          (url, fit) => SizedBox(key: ValueKey('net:$url'));
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('GoogleFonts') || text.contains('google_fonts')) {
          return;
        }
        previous?.call(details);
      };
      addTearDown(() => FlutterError.onError = previous);
    });
    tearDown(() => debugAppUploadNetworkImageBuilder = null);

    const stored = 'https://x/old.jpg';

    _testWidgets('ONE picture: the saved one, replaced by a new upload',
        (tester) async {
      final t = _FakeTarget();
      final host = await _pump(tester,
          _I1Host(storedLink: stored, picker: _FakePicker(_picked()), target: t));
      expect(find.byKey(const ValueKey('net:$stored')), findsOneWidget);
      expect(_image, findsOneWidget);
      await tester.tap(_choose);
      await tester.pump();
      // Replace notice before the picker (a file is already there).
      expect(find.text(kAppUploadReplaceNotice), findsOneWidget);
      expect(t.uploaded.single.storagePath,
          startsWith('iame_bucket/entry_documents/'));
      t.completer.complete('https://x/new.jpg');
      await tester.pump();
      await tester.pump();
      expect(host.model.uploadedFileUrl_uploadDataTrans, 'https://x/new.jpg');
      expect(find.byKey(const ValueKey('net:https://x/new.jpg')), findsOneWidget);
      expect(find.byKey(const ValueKey('net:$stored')), findsNothing);
      expect(_image, findsOneWidget);
    });

    _testWidgets('Remove: no picture, Save keeps old link, Submit refused; '
        'a new upload is written', (tester) async {
      final t = _FakeTarget();
      final host = await _pump(tester,
          _I1Host(storedLink: stored, picker: _FakePicker(_picked()), target: t));
      expect(find.text('Remove'), findsOneWidget);
      await tester.tap(_remove);
      await tester.pump();
      expect(_image, findsNothing);
      expect(_remove, findsNothing);
      expect(t.uploaded, isEmpty); // storage untouched
      expect(_writtenLink(host.model, stored), stored);
      expect(_submitGateRefuses(host.model, stored), isTrue);

      await tester.tap(_choose);
      await tester.pump();
      t.completer.complete('https://x/new.jpg');
      await tester.pump();
      await tester.pump();
      expect(host.model.paymentProofRemoved, isFalse);
      expect(_submitGateRefuses(host.model, stored), isFalse);
      expect(_writtenLink(host.model, stored), 'https://x/new.jpg');
      expect(_image, findsOneWidget);
    });

    _testWidgets('locked: picture only, no Select / Remove', (tester) async {
      await _pump(
          tester,
          _I1Host(
              storedLink: stored,
              locked: true,
              picker: _FakePicker(_picked()),
              target: _FakeTarget()));
      expect(_image, findsOneWidget);
      expect(_choose, findsNothing);
      expect(_remove, findsNothing);
      expect(find.text('Uploaded Transcation Image'), findsOneWidget);
    });

    _testWidgets('no file yet: Select, no Remove', (tester) async {
      await _pump(tester,
          _I1Host(storedLink: null, picker: _FakePicker(null), target: _FakeTarget()));
      expect(find.text('Select'), findsOneWidget);
      expect(_remove, findsNothing);
      expect(find.text(kAppUploadReplaceNotice), findsNothing);
    });

    testWidgets('late upload after the block is disposed is kept (Back)',
        (tester) async {
      final t = _FakeTarget();
      final host = await _pump(tester,
          _I1Host(storedLink: null, picker: _FakePicker(_picked()), target: t));
      await tester.tap(_choose);
      await tester.pump();
      expect(t.uploaded, hasLength(1));
      // Page 6 leaves the PageView (no keep-alive); the page State stays.
      host.hideBlock();
      await tester.pump();
      expect(find.byType(AppFileUpload), findsNothing);
      t.completer.complete('https://x/late.jpg');
      await tester.pump();
      expect(host.model.uploadedFileUrl_uploadDataTrans, 'https://x/late.jpg');
      expect(host.model.uploadedLocalFile_uploadDataTrans.bytes, isNotEmpty);
      expect(_writtenLink(host.model, null), 'https://x/late.jpg');
      expect(tester.takeException(), isNull);
    });
  });
}

/// The page's AppFileUpload call (squashed), up to the end of onRemove.
const _pageCall = 'AppFileUpload(spec:kIamePaymentProofUpload,'
    "label:locked?'UploadedTranscationImage':'UploadtheTranscation',"
    'url:_model.paymentProofShownUrl(iameRegistrationEventRegistrationsRow?.attachmentLink),'
    'locked:locked,'
    'accentColor:FlutterFlowTheme.of(context).tertiary,'
    'onUploaded:(url,file){safeSetState((){'
    '_model.uploadedLocalFile_uploadDataTrans=file;'
    '_model.uploadedFileUrl_uploadDataTrans=url;'
    '_model.paymentProofRemoved=false;});},'
    'onRemove:(){_model.removePaymentProof();safeSetState((){});},),';

/// Save / Submit `attachmentLink` value (same expression as [_attachmentWrite]).
String? _writtenLink(IameRegistrationModel m, String? storedLink) =>
    m.uploadedFileUrl_uploadDataTrans != ''
        ? m.uploadedFileUrl_uploadDataTrans
        : storedLink;

/// The page's Submit proof gate.
bool _submitGateRefuses(IameRegistrationModel m, String? storedLink) =>
    m.uploadedFileUrl_uploadDataTrans.isEmpty &&
    m.paymentProofStoredLink(storedLink).isEmpty;

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

SelectedFile _picked() => SelectedFile(
      storagePath: 'iame_bucket/entry_documents/7.jpg',
      bytes: _png,
      originalFilename: 'pay.jpg',
    );

class _FakePicker extends AppFilePicker {
  _FakePicker(this.result);
  final SelectedFile? result;

  @override
  Future<SelectedFile?> pick(BuildContext context, AppPickRules rules,
      {String? storageFolderPath}) async {
    expect(rules, same(kIamePaymentProofUpload.pick));
    expect(storageFolderPath, 'iame_bucket/entry_documents');
    return result;
  }
}

class _FakeTarget extends UploadTarget {
  @override
  String? get folder => kIamePaymentProofUpload.target!.folder;
  final completer = Completer<String?>();
  final uploaded = <SelectedFile>[];

  @override
  Future<String?> upload(SelectedFile file) {
    uploaded.add(file);
    return completer.future;
  }
}

/// I1 preset with a fake target (everything else identical).
AppUploadSpec _i1With(UploadTarget target) {
  const s = kIamePaymentProofUpload;
  return AppUploadSpec(
    id: s.id,
    kind: s.kind,
    pick: s.pick,
    target: target,
    buttonLabel: s.buttonLabel,
    removeLabel: s.removeLabel,
    messages: s.messages,
    emptyValues: s.emptyValues,
    preview: s.preview,
    replaceNotice: s.replaceNotice,
  );
}

/// Host that owns an [IameRegistrationModel] and wires AppFileUpload with the
/// same statements as the page ([_pageCall]).
class _I1Host extends StatefulWidget {
  const _I1Host({
    required this.storedLink,
    required this.picker,
    required this.target,
    this.locked = false,
  });
  final String? storedLink;
  final AppFilePicker picker;
  final UploadTarget target;
  final bool locked;

  @override
  State<_I1Host> createState() => _I1HostState();
}

class _I1HostState extends State<_I1Host> {
  final model = IameRegistrationModel();
  bool _showBlock = true;

  void hideBlock() => setState(() => _showBlock = false);

  @override
  Widget build(BuildContext context) {
    final locked = widget.locked;
    final _model = model;
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: !_showBlock
            ? const SizedBox()
            : AppFileUpload(
                spec: _i1With(widget.target),
                picker: widget.picker,
                label: locked
                    ? 'Uploaded Transcation Image'
                    : 'Upload the Transcation',
                url: _model.paymentProofShownUrl(widget.storedLink),
                locked: locked,
                onUploaded: (url, file) {
                  safeSetState(() {
                    _model.uploadedLocalFile_uploadDataTrans = file;
                    _model.uploadedFileUrl_uploadDataTrans = url;
                    _model.paymentProofRemoved = false;
                  });
                },
                onRemove: () {
                  _model.removePaymentProof();
                  safeSetState(() {});
                },
              ),
      ),
    );
  }
}

Future<_I1HostState> _pump(WidgetTester tester, _I1Host host) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: host));
  await tester.pump();
  return tester.state<_I1HostState>(find.byType(_I1Host));
}

final _choose = find.byKey(const ValueKey('appFileUploadChoose'));
final _remove = find.byKey(const ValueKey('appFileUploadRemove'));
final _image = find.byKey(const ValueKey('appFileUploadImage'));

/// testWidgets that lets the styled message (SnackBar, 5 s) finish.
void _testWidgets(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
    });
