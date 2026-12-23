// QA (UP1 step 5, 2026-12-23): IAME payment proof (I1) on AppFileUpload -
// edge cases not covered by iame_upload_spot_test.dart:
// - an upload finishing after the WHOLE form State is gone does not throw and
//   does not touch the model; failures after dispose never call the parent;
// - Remove is ignored while an upload runs (block-level `_working` guard);
// - no replace notice after Remove (nothing is shown any more);
// - Submit gate == HEAD expression whenever Remove was not used;
// - layout: 320 px phone at 2x text (unlocked with picture, locked empty '-'),
//   48 dp buttons.
// Host wires AppFileUpload with the same statements as the page (the page
// call itself is pinned by iame_upload_spot_test.dart `_pageCall`).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';
import 'package:race_central/flutter_flow/flutter_flow_util.dart'
    show StatefulWidgetExtensions;
import 'package:race_central/flutter_flow/upload_data.dart';
import 'package:race_central/pages/user_pages/iame_pages/iame_registration/iame_registration_model.dart';

void main() {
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

  test('Submit gate equals the HEAD expression when Remove was not used', () {
    for (final link in <String?>[null, '', stored]) {
      for (final fresh in ['', 'https://x/new.jpg']) {
        final m = IameRegistrationModel()..uploadedFileUrl_uploadDataTrans = fresh;
        final now = m.uploadedFileUrl_uploadDataTrans.isEmpty &&
            m.paymentProofStoredLink(link).isEmpty;
        final head =
            m.uploadedFileUrl_uploadDataTrans.isEmpty && (link ?? '').isEmpty;
        expect(now, head, reason: 'link=$link fresh=$fresh');
      }
    }
  });

  testWidgets('upload finishing after the whole form is gone: no throw, '
      'model untouched', (tester) async {
    final t = _FakeTarget();
    final host = await _pump(tester,
        _I1Host(storedLink: null, picker: _FakePicker(_picked()), target: t));
    final model = host.model;
    await tester.tap(_choose);
    await tester.pump();
    expect(t.uploaded, hasLength(1));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    t.completer.complete('https://x/late.jpg');
    await tester.pump();
    expect(tester.takeException(), isNull);
    // safeSetState skips the callback when the form State is unmounted.
    expect(model.uploadedFileUrl_uploadDataTrans, '');
  });

  for (final mode in ['null url', 'exception']) {
    testWidgets('failed upload ($mode) after the block is disposed: parent '
        'not called', (tester) async {
      final t = _FakeTarget();
      final host = await _pump(tester,
          _I1Host(storedLink: stored, picker: _FakePicker(_picked()), target: t));
      await tester.tap(_choose);
      await tester.pump();
      host.hideBlock();
      await tester.pump();
      if (mode == 'null url') {
        t.completer.complete(null);
      } else {
        t.completer.completeError(Exception('net'));
      }
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(host.uploadedCalls, 0);
      expect(host.model.uploadedFileUrl_uploadDataTrans, '');
      expect(host.model.paymentProofShownUrl(stored), stored);
      await tester.pump(const Duration(seconds: 6));
    });
  }

  testWidgets('Remove is ignored while an upload runs', (tester) async {
    final t = _FakeTarget();
    final host = await _pump(tester,
        _I1Host(storedLink: stored, picker: _FakePicker(_picked()), target: t));
    await tester.tap(_choose);
    await tester.pump();
    expect(_remove, findsOneWidget);
    await tester.tap(_remove);
    await tester.pump();
    expect(host.model.paymentProofRemoved, isFalse);
    t.completer.complete('https://x/new.jpg');
    await tester.pump();
    await tester.pump();
    expect(host.model.uploadedFileUrl_uploadDataTrans, 'https://x/new.jpg');
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('no replace notice after Remove', (tester) async {
    final t = _FakeTarget();
    await _pump(tester,
        _I1Host(storedLink: stored, picker: _FakePicker(_picked()), target: t));
    await tester.tap(_remove);
    await tester.pump();
    await tester.tap(_choose);
    await tester.pump();
    expect(find.text(kAppUploadReplaceNotice), findsNothing);
    t.completer.complete('https://x/new.jpg');
    await tester.pump();
    await tester.pump(const Duration(seconds: 6));
  });

  for (final locked in [false, true]) {
    testWidgets('320 px at 2x text, locked=$locked: no overflow, 48 dp',
        (tester) async {
      await _pump(
          tester,
          _I1Host(
              storedLink: locked ? null : stored,
              locked: locked,
              picker: _FakePicker(null),
              target: _FakeTarget()),
          size: const Size(320, 568),
          textScale: 2.0);
      expect(tester.takeException(), isNull);
      if (locked) {
        expect(find.text('Uploaded Transcation Image'), findsOneWidget);
        expect(find.byKey(const ValueKey('appFileUploadNone')), findsOneWidget);
        expect(_choose, findsNothing);
      } else {
        expect(find.text('Upload the Transcation'), findsOneWidget);
        expect(tester.getSize(_choose).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(_remove).height, greaterThanOrEqualTo(48));
        expect(tester.getRect(_remove).right, lessThanOrEqualTo(320));
      }
    });
  }
}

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
          {String? storageFolderPath}) async =>
      result;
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
  int uploadedCalls = 0;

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
                  uploadedCalls++;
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

Future<_I1HostState> _pump(WidgetTester tester, _I1Host host,
    {Size size = const Size(400, 900), double textScale = 1.0}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: host,
      ),
    ),
  ));
  await tester.pump();
  return tester.state<_I1HostState>(find.byType(_I1Host));
}

final _choose = find.byKey(const ValueKey('appFileUploadChoose'));
final _remove = find.byKey(const ValueKey('appFileUploadRemove'));
