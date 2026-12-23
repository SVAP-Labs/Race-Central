// UP1 (2026-12-23): AppFileUpload states and behaviour, with a fake picker and
// a fake UploadTarget (never Firebase/Supabase).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';
import 'package:race_central/flutter_flow/upload_data.dart';
import 'package:race_central/flutter_flow/uploaded_file.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

SelectedFile _picked(String path) => SelectedFile(
      storagePath: path,
      bytes: _png,
      originalFilename: path.split('/').last,
    );

class _FakePicker extends AppFilePicker {
  _FakePicker(this.result);
  SelectedFile? result;
  final calls = <(AppPickRules, String?)>[];

  @override
  Future<SelectedFile?> pick(BuildContext context, AppPickRules rules,
      {String? storageFolderPath}) async {
    calls.add((rules, storageFolderPath));
    return result;
  }
}

class _FakeTarget extends UploadTarget {
  _FakeTarget({this.folder});
  @override
  final String? folder;
  Completer<String?> completer = Completer<String?>();
  final uploaded = <SelectedFile>[];

  @override
  Future<String?> upload(SelectedFile file) {
    uploaded.add(file);
    return completer.future;
  }
}

AppUploadSpec _withTarget(AppUploadSpec s, UploadTarget? target) =>
    AppUploadSpec(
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

/// J2 preset with a fake target and no inline PDF viewer (it would download).
AppUploadSpec _j2NoInline(UploadTarget target) => AppUploadSpec(
      id: kJkInsurancePdfUpload.id,
      kind: kJkInsurancePdfUpload.kind,
      pick: kJkInsurancePdfUpload.pick,
      target: target,
      buttonLabel: kJkInsurancePdfUpload.buttonLabel,
      removeLabel: kJkInsurancePdfUpload.removeLabel,
      messages: kJkInsurancePdfUpload.messages,
      emptyValues: kJkInsurancePdfUpload.emptyValues,
      replaceNotice: kJkInsurancePdfUpload.replaceNotice,
    );

/// Parent that owns the value like a screen does.
class _Host extends StatefulWidget {
  const _Host({
    required this.spec,
    required this.picker,
    this.initialUrl,
    this.locked = false,
    this.withRemove = false,
    this.runAction,
  });
  final AppUploadSpec spec;
  final AppFilePicker picker;
  final String? initialUrl;
  final bool locked;
  final bool withRemove;
  final Future<void> Function(Future<void> Function())? runAction;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late String? url = widget.initialUrl;
  FFUploadedFile? local;
  int uploads = 0;
  int picks = 0;
  int removes = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: AppFileUpload(
            spec: widget.spec,
            label: 'Document',
            url: url,
            localFile: local,
            locked: widget.locked,
            picker: widget.picker,
            runAction: widget.runAction,
            onUploaded: (u, f) => setState(() {
              uploads++;
              url = u;
              local = f;
            }),
            onPicked: (f) => setState(() {
              picks++;
              local = f;
            }),
            onRemove: widget.withRemove
                ? () => setState(() {
                      removes++;
                      url = '';
                    })
                : null,
          ),
        ),
      );
}

Future<_HostState> _pump(WidgetTester tester, _Host host) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: host));
  await tester.pump();
  return tester.state<_HostState>(find.byType(_Host));
}

final _choose = find.byKey(const ValueKey('appFileUploadChoose'));
final _remove = find.byKey(const ValueKey('appFileUploadRemove'));
final _image = find.byKey(const ValueKey('appFileUploadImage'));
final _pdf = find.byKey(const ValueKey('appFileUploadPdf'));
final _empty = find.byKey(const ValueKey('appFileUploadEmpty'));
final _uploadingBar = find.byKey(const ValueKey('appFileUploadUploading'));

/// testWidgets that lets the styled message (SnackBar, 5 s) finish.
void _testWidgets(String name, Future<void> Function(WidgetTester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
    });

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

  // J1 behaviour with a fake target: messages shown, exceptions = failure.
  AppUploadSpec j1(_FakeTarget t) => _withTarget(kJkIdProofUpload, t);

  _testWidgets('empty state: placeholder + Choose button', (tester) async {
    final t = _FakeTarget();
    await _pump(tester, _Host(spec: j1(t), picker: _FakePicker(null)));
    expect(_empty, findsOneWidget);
    expect(find.text('Upload ID Proof (Only Image)'), findsOneWidget);
    expect(_remove, findsNothing);
  });

  _testWidgets('cancel keeps the previous file, no upload, no message',
      (tester) async {
    final t = _FakeTarget();
    final picker = _FakePicker(null);
    final host = await _pump(tester,
        _Host(spec: j1(t), picker: picker, initialUrl: 'https://x/old.png'));
    await tester.tap(_choose);
    await tester.pump();
    expect(picker.calls, hasLength(1));
    expect(t.uploaded, isEmpty);
    expect(host.url, 'https://x/old.png');
    expect(host.uploads, 0);
    expect(find.byKey(const ValueKey('net:https://x/old.png')), findsOneWidget);
    // Only the replace notice (J1 has a file); no upload message.
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Your current file will be replaced by the new one.'),
        findsOneWidget);
    expect(find.text('Upload failed. Please try again.'), findsNothing);
  });

  _testWidgets('upload: inline progress, then onUploaded + success message',
      (tester) async {
    final t = _FakeTarget();
    final host = await _pump(tester,
        _Host(spec: j1(t), picker: _FakePicker(_picked('users/u/uploads/5.jpg'))));
    await tester.tap(_choose);
    await tester.pump();
    expect(_uploadingBar, findsOneWidget);
    expect(find.text('Uploading file...'), findsOneWidget);
    expect(t.uploaded.single.storagePath, 'users/u/uploads/5.jpg');

    t.completer.complete('https://x/new.jpg');
    await tester.pump();
    await tester.pump();
    expect(_uploadingBar, findsNothing);
    expect(host.uploads, 1);
    expect(host.url, 'https://x/new.jpg');
    expect(host.local!.name, '5.jpg');
    expect(find.text('ID proof uploaded.'), findsOneWidget);
    expect(find.byKey(const ValueKey('net:https://x/new.jpg')), findsOneWidget);
  });

  _testWidgets('double tap while uploading uploads once', (tester) async {
    final t = _FakeTarget();
    await _pump(tester,
        _Host(spec: j1(t), picker: _FakePicker(_picked('a/1.jpg'))));
    await tester.tap(_choose);
    await tester.pump();
    await tester.tap(_choose);
    await tester.pump();
    expect(t.uploaded, hasLength(1));
    t.completer.complete('u');
    await tester.pump();
  });

  _testWidgets('failure (no URL) keeps the previous file and shows the message',
      (tester) async {
    final t = _FakeTarget();
    final host = await _pump(
        tester,
        _Host(
            spec: j1(t),
            picker: _FakePicker(_picked('a/1.jpg')),
            initialUrl: 'https://x/old.png'));
    await tester.tap(_choose);
    await tester.pump();
    t.completer.complete(null);
    await tester.pump();
    await tester.pump();
    expect(host.url, 'https://x/old.png');
    expect(host.uploads, 0);
    // SnackBar + inline error line.
    expect(find.text('Upload failed. Please try again.'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('net:https://x/old.png')), findsOneWidget);
  });

  _testWidgets('exception counts as failure when the spot says so (J1)',
      (tester) async {
    final t = _FakeTarget();
    final host = await _pump(tester,
        _Host(spec: j1(t), picker: _FakePicker(_picked('a/1.jpg'))));
    await tester.tap(_choose);
    await tester.pump();
    t.completer.completeError(Exception('net'));
    await tester.pump();
    await tester.pump();
    expect(host.uploads, 0);
    expect(find.text('Upload failed. Please try again.'), findsWidgets);
  });

  _testWidgets('exception shows no message where today it did not (P1)',
      (tester) async {
    final t = _FakeTarget();
    final host = await _pump(
        tester,
        _Host(
            spec: _withTarget(kEditProfilePhotoUpload, t),
            picker: _FakePicker(_picked('a/1.jpg')),
            initialUrl: 'https://x/me.png'));
    await tester.tap(_choose);
    await tester.pump();
    t.completer.completeError(Exception('net'));
    await tester.pump();
    await tester.pump();
    expect(host.uploads, 0);
    expect(host.url, 'https://x/me.png');
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Failed to upload data'), findsNothing);
  });

  _testWidgets('P1 texts: Success! / Failed to upload data', (tester) async {
    final t = _FakeTarget();
    await _pump(
        tester,
        _Host(
            spec: _withTarget(kEditProfilePhotoUpload, t),
            picker: _FakePicker(_picked('a/1.png'))));
    await tester.tap(_choose);
    await tester.pump();
    t.completer.complete('u');
    await tester.pump();
    await tester.pump();
    expect(find.text('Success!'), findsOneWidget);
  });

  _testWidgets('invalid format is refused before upload (webp)',
      (tester) async {
    final t = _FakeTarget();
    final host = await _pump(tester,
        _Host(spec: j1(t), picker: _FakePicker(_picked('a/1.webp'))));
    await tester.tap(_choose);
    await tester.pump();
    expect(t.uploaded, isEmpty);
    expect(host.uploads, 0);
    expect(find.text('Invalid file format: image/webp'), findsOneWidget);
  });

  _testWidgets('PDF spot has no format check and shows a PDF tile',
      (tester) async {
    final t = _FakeTarget(folder: '05_insurance_pdfs');
    final picker = _FakePicker(_picked('05_insurance_pdfs/7.pdf'));
    final spec = AppUploadSpec(
      id: 'J2-test',
      kind: AppFileKind.pdf,
      pick: kJkInsurancePdfUpload.pick,
      target: t,
      buttonLabel: 'Choose PDF',
      removeLabel: 'Remove PDF',
      messages: kJkInsurancePdfUpload.messages,
      emptyValues: kJkInsurancePdfUpload.emptyValues,
      // No inline viewer in tests (it would download).
    );
    final host =
        await _pump(tester, _Host(spec: spec, picker: picker, withRemove: true));
    await tester.tap(_choose);
    await tester.pump();
    expect(picker.calls.single.$2, '05_insurance_pdfs');
    t.completer.complete('https://sb/jk_bucket/05_insurance_pdfs/7.pdf');
    await tester.pump();
    await tester.pump();
    expect(host.uploads, 1);
    expect(_pdf, findsOneWidget);
    expect(find.text('7.pdf'), findsOneWidget);
    expect(find.byKey(const ValueKey('appFileUploadPdfView')), findsOneWidget);
    expect(_image, findsNothing);
    expect(find.text('Insurance PDF uploaded.'), findsOneWidget);
  });

  _testWidgets("'NA' means no PDF; Remove only calls the parent",
      (tester) async {
    final spec = AppUploadSpec(
      id: 'J2-test',
      kind: AppFileKind.pdf,
      pick: kJkInsurancePdfUpload.pick,
      target: _FakeTarget(),
      buttonLabel: 'Choose PDF',
      removeLabel: 'Remove PDF',
      emptyValues: kJkInsurancePdfUpload.emptyValues,
    );
    await _pump(tester,
        _Host(spec: spec, picker: _FakePicker(null), initialUrl: 'NA', withRemove: true));
    expect(_empty, findsOneWidget);
    expect(_remove, findsNothing);

    await tester.pumpWidget(const SizedBox());
    final host = await _pump(
        tester,
        _Host(
            spec: spec,
            picker: _FakePicker(null),
            initialUrl: 'https://sb/a.pdf',
            withRemove: true));
    expect(_pdf, findsOneWidget);
    await tester.tap(_remove);
    await tester.pump();
    expect(host.removes, 1);
    expect(host.url, '');
    expect(_empty, findsOneWidget);
  });

  _testWidgets('image url shows an image preview, not a PDF tile',
      (tester) async {
    await _pump(
        tester,
        _Host(
            spec: j1(_FakeTarget()),
            picker: _FakePicker(null),
            initialUrl: 'https://x/id.jpg'));
    expect(_image, findsOneWidget);
    expect(_pdf, findsNothing);
  });

  _testWidgets('imageOrPdf picks the preview from the URL', (tester) async {
    final spec = AppUploadSpec(
      id: 'mixed',
      kind: AppFileKind.imageOrPdf,
      pick: const AppPickRules(source: AppPickSource.files),
      target: _FakeTarget(),
      buttonLabel: 'Choose',
    );
    await _pump(tester,
        _Host(spec: spec, picker: _FakePicker(null), initialUrl: 'https://x/a.PDF?t=1'));
    expect(_pdf, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester,
        _Host(spec: spec, picker: _FakePicker(null), initialUrl: 'https://x/a.png'));
    expect(_image, findsOneWidget);
  });

  _testWidgets('locked = view only (no buttons), file still shown',
      (tester) async {
    await _pump(
        tester,
        _Host(
            spec: j1(_FakeTarget()),
            picker: _FakePicker(null),
            initialUrl: 'https://x/id.jpg',
            locked: true,
            withRemove: true));
    expect(_image, findsOneWidget);
    expect(_choose, findsNothing);
    expect(_remove, findsNothing);
  });

  _testWidgets('locked without a file shows a dash', (tester) async {
    await _pump(tester,
        _Host(spec: j1(_FakeTarget()), picker: _FakePicker(null), locked: true));
    expect(find.byKey(const ValueKey('appFileUploadNone')), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    expect(_empty, findsNothing);
  });

  _testWidgets('deferred mode (S1): pick only, bytes shown, no upload/message',
      (tester) async {
    final picker = _FakePicker(_picked('users/u/uploads/9.jpg'));
    final host = await _pump(
        tester, _Host(spec: kEngineSealPhotoUpload, picker: picker));
    await tester.tap(_choose);
    await tester.pump();
    expect(picker.calls.single.$2, isNull); // same pick folder as today
    expect(host.picks, 1);
    expect(host.uploads, 0);
    expect(host.local!.bytes, _png);
    expect(_image, findsOneWidget);
    expect(find.byType(Image), findsOneWidget); // memory image
    expect(find.byType(SnackBar), findsNothing);
  });

  _testWidgets('deferred mode: cancel keeps the kept bytes', (tester) async {
    final picker = _FakePicker(_picked('a/1.jpg'));
    final host = await _pump(
        tester, _Host(spec: kEngineSealPhotoUpload, picker: picker));
    await tester.tap(_choose);
    await tester.pump();
    final first = host.local;
    picker.result = null;
    await tester.tap(_choose);
    await tester.pump();
    expect(host.local, same(first));
    expect(host.picks, 1);
  });

  _testWidgets('picker gets the spot rules and the target folder (I1)',
      (tester) async {
    final picker = _FakePicker(null);
    final t = _FakeTarget(folder: kIamePaymentProofUpload.target!.folder);
    await _pump(tester,
        _Host(spec: _withTarget(kIamePaymentProofUpload, t), picker: picker));
    await tester.tap(_choose);
    await tester.pump();
    final (rules, folder) = picker.calls.single;
    expect(rules, same(kIamePaymentProofUpload.pick));
    expect(folder, 'iame_bucket/entry_documents');
  });

  _testWidgets('runAction wraps the whole choose action', (tester) async {
    var runs = 0;
    final picker = _FakePicker(null);
    await _pump(
        tester,
        _Host(
          spec: j1(_FakeTarget()),
          picker: picker,
          runAction: (action) async {
            runs++;
            await action();
          },
        ));
    await tester.tap(_choose);
    await tester.pump();
    expect(runs, 1);
    expect(picker.calls, hasLength(1));
  });

  _testWidgets('circle preview for the profile photo', (tester) async {
    await _pump(
        tester,
        _Host(
            spec: _withTarget(kEditProfilePhotoUpload, _FakeTarget()),
            picker: _FakePicker(null)));
    expect(_empty, findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
    expect(find.text('Choose Photo'), findsOneWidget);
  });

  // ---- UP1 step 3+4: JK spots (J1 ID proof, J2 insurance PDF) ----

  group('J1 / J2 today: failures keep the previous file, same texts', () {
    for (final (name, spec, old, pick) in [
      ('J1', (_FakeTarget t) => j1(t), 'https://x/old.png', 'users/u/uploads/1.jpg'),
      ('J2', (_FakeTarget t) => _j2NoInline(t), 'https://sb/old.pdf',
          '05_insurance_pdfs/1.pdf'),
    ]) {
      _testWidgets('$name cancel: no upload, no message', (tester) async {
        final t = _FakeTarget();
        final host = await _pump(tester,
            _Host(spec: spec(t), picker: _FakePicker(null), initialUrl: old));
        await tester.tap(_choose);
        await tester.pump();
        expect(t.uploaded, isEmpty);
        expect(host.url, old);
        expect(host.uploads, 0);
        expect(find.text('Upload failed. Please try again.'), findsNothing);
      });

      for (final threw in [false, true]) {
        _testWidgets('$name ${threw ? 'exception' : 'no URL'}: previous kept',
            (tester) async {
          final t = _FakeTarget();
          final host = await _pump(tester,
              _Host(spec: spec(t), picker: _FakePicker(_picked(pick)), initialUrl: old));
          await tester.tap(_choose);
          await tester.pump();
          expect(t.uploaded.single.storagePath, pick);
          threw
              ? t.completer.completeError(Exception('net'))
              : t.completer.complete(null);
          await tester.pump();
          await tester.pump();
          expect(host.url, old);
          expect(host.uploads, 0);
          expect(find.text('Upload failed. Please try again.'), findsWidgets);
        });
      }
    }

    _testWidgets('J2 success: url handed to the parent + message',
        (tester) async {
      final t = _FakeTarget();
      final host = await _pump(
          tester,
          _Host(
              spec: _j2NoInline(t),
              picker: _FakePicker(_picked('05_insurance_pdfs/2.pdf')),
              initialUrl: 'NA'));
      await tester.tap(_choose);
      await tester.pump();
      t.completer.complete('https://sb/jk_bucket/05_insurance_pdfs/2.pdf');
      await tester.pump();
      await tester.pump();
      expect(host.url, 'https://sb/jk_bucket/05_insurance_pdfs/2.pdf');
      expect(host.local!.name, '2.pdf');
      expect(find.text('Insurance PDF uploaded.'), findsOneWidget);
    });

    _testWidgets('page busy guard stays set during the whole pick + upload',
        (tester) async {
      // Mimics the JK `_runBusy`: Next / Submit / Save return while busy.
      var busy = false;
      var blocked = 0;
      Future<void> runBusy(Future<void> Function() action) async {
        if (busy) {
          blocked++;
          return;
        }
        busy = true;
        try {
          await action();
        } finally {
          busy = false;
        }
      }

      final t = _FakeTarget();
      await _pump(
          tester,
          _Host(
              spec: j1(t),
              picker: _FakePicker(_picked('a/1.jpg')),
              runAction: runBusy));
      await tester.tap(_choose);
      await tester.pump();
      expect(busy, isTrue);
      await runBusy(() async {}); // e.g. Save & Next tapped while uploading
      expect(blocked, 1);
      await tester.tap(_choose); // second tap: ignored by the component itself
      await tester.pump();
      expect(t.uploaded, hasLength(1));
      t.completer.complete('u');
      await tester.pump();
      await tester.pump();
      expect(busy, isFalse);
    });
  });

  group('J1 / J2 Remove (user 2026-12-23)', () {
    for (final (name, spec, url, label) in [
      ('J1', (_FakeTarget t) => j1(t), 'https://x/id.png', 'Remove ID Proof'),
      ('J2', (_FakeTarget t) => _j2NoInline(t), 'https://sb/a.pdf', 'Remove PDF'),
    ]) {
      _testWidgets('$name Remove clears via the parent only', (tester) async {
        final t = _FakeTarget();
        final picker = _FakePicker(_picked('a/1.jpg'));
        final host = await _pump(
            tester,
            _Host(spec: spec(t), picker: picker, initialUrl: url, withRemove: true));
        expect(find.text(label), findsOneWidget);
        await tester.tap(_remove);
        await tester.pump();
        expect(host.removes, 1);
        expect(host.url, '');
        expect(picker.calls, isEmpty);
        expect(t.uploaded, isEmpty);
        expect(_remove, findsNothing);
        expect(_empty, findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
      });

      _testWidgets('$name locked: no Choose, no Remove', (tester) async {
        await _pump(
            tester,
            _Host(
                spec: spec(_FakeTarget()),
                picker: _FakePicker(null),
                initialUrl: url,
                locked: true,
                withRemove: true));
        expect(_choose, findsNothing);
        expect(_remove, findsNothing);
      });
    }

    _testWidgets('Remove is ignored while an upload runs', (tester) async {
      final t = _FakeTarget();
      final host = await _pump(
          tester,
          _Host(
              spec: j1(t),
              picker: _FakePicker(_picked('a/1.jpg')),
              initialUrl: 'https://x/id.png',
              withRemove: true));
      await tester.tap(_choose);
      await tester.pump();
      await tester.tap(_remove);
      await tester.pump();
      expect(host.removes, 0);
      t.completer.complete('https://x/new.png');
      await tester.pump();
      await tester.pump();
      expect(host.url, 'https://x/new.png');
    });
  });

  group('replace notice (user 2026-12-23)', () {
    const notice = 'Your current file will be replaced by the new one.';

    test('only the JK and IAME presets have it', () {
      expect(kAppUploadReplaceNotice, notice);
      expect(kJkIdProofUpload.replaceNotice, notice);
      expect(kJkInsurancePdfUpload.replaceNotice, notice);
      expect(kIamePaymentProofUpload.replaceNotice, notice); // I1 2026-12-23
      for (final s in [
        kEditProfilePhotoUpload,
        kCreateProfilePhotoUpload,
        kEngineSealPhotoUpload,
      ]) {
        expect(s.replaceNotice, isNull, reason: s.id);
      }
    });

    _testWidgets('J1 with a file: info message, then the picker opens',
        (tester) async {
      final picker = _FakePicker(null);
      final host = await _pump(tester,
          _Host(spec: j1(_FakeTarget()), picker: picker, initialUrl: 'https://x/id.png'));
      await tester.tap(_choose);
      await tester.pump();
      expect(find.text(notice), findsOneWidget);
      expect(picker.calls, hasLength(1)); // no extra confirm step
      expect(host.url, 'https://x/id.png'); // cancel still keeps it
    });

    _testWidgets('J1 empty box: no notice', (tester) async {
      final picker = _FakePicker(null);
      await _pump(tester, _Host(spec: j1(_FakeTarget()), picker: picker));
      await tester.tap(_choose);
      await tester.pump();
      expect(find.text(notice), findsNothing);
      expect(picker.calls, hasLength(1));
    });

    _testWidgets("J2: notice with a PDF, none for 'NA'", (tester) async {
      await _pump(tester,
          _Host(spec: _j2NoInline(_FakeTarget()), picker: _FakePicker(null), initialUrl: 'NA'));
      await tester.tap(_choose);
      await tester.pump();
      expect(find.text(notice), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await _pump(
          tester,
          _Host(
              spec: _j2NoInline(_FakeTarget()),
              picker: _FakePicker(null),
              initialUrl: 'https://sb/a.pdf'));
      await tester.tap(_choose);
      await tester.pump();
      expect(find.text(notice), findsOneWidget);
    });

    _testWidgets('profile photo (P1) never shows it', (tester) async {
      await _pump(
          tester,
          _Host(
              spec: _withTarget(kEditProfilePhotoUpload, _FakeTarget()),
              picker: _FakePicker(null),
              initialUrl: 'https://x/me.png'));
      await tester.tap(_choose);
      await tester.pump();
      expect(find.text(notice), findsNothing);
    });

    _testWidgets('busy page: no notice, no pick', (tester) async {
      final picker = _FakePicker(null);
      await _pump(
          tester,
          _Host(
              spec: j1(_FakeTarget()),
              picker: picker,
              initialUrl: 'https://x/id.png',
              runAction: (_) async {}));
      await tester.tap(_choose);
      await tester.pump();
      expect(find.text(notice), findsNothing);
      expect(picker.calls, isEmpty);
    });
  });

  group('source sheet: slim buttons (2026-12-22 decision)', () {
    Future<List<MediaSource?>> openSheet(WidgetTester tester) async {
      final results = <MediaSource?>[];
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  results.add(await showAppMediaSourceSheet(context)),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('mobile: title + Gallery and Camera buttons, 48 dp, no tiles',
        (tester) async {
      await openSheet(tester);
      expect(find.text('Choose Source'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      for (final key in ['appMediaSourceGallery', 'appMediaSourceCamera']) {
        final f = find.byKey(ValueKey(key));
        expect(f, findsOneWidget, reason: key);
        expect(tester.getSize(f).height, 48.0, reason: key);
      }
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
    });

    testWidgets('tap returns the source; dismiss returns null',
        (tester) async {
      final results = await openSheet(tester);
      await tester.tap(find.byKey(const ValueKey('appMediaSourceCamera')));
      await tester.pumpAndSettle();
      expect(results, [MediaSource.camera]);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('appMediaSourceGallery')));
      await tester.pumpAndSettle();
      expect(results.last, MediaSource.photoGallery);

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10)); // barrier
      await tester.pumpAndSettle();
      expect(results, [MediaSource.camera, MediaSource.photoGallery, null]);
    });
  });

  test('source choices: web = Gallery only, mobile = Gallery + Camera', () {
    expect(appMediaSourceChoices(isWeb: true), [MediaSource.photoGallery]);
    expect(appMediaSourceChoices(isWeb: false),
        [MediaSource.photoGallery, MediaSource.camera]);
  });

  test('PDF tile file name', () {
    expect(appUploadFileName('https://x/a/b%20c.pdf', null), 'b c.pdf');
    expect(appUploadFileName(null, 'local.pdf'), 'local.pdf');
    expect(appUploadFileName(null, ''), 'PDF file');
  });

  test('appUploadFileName: decoded once, a literal % does not throw', () {
    expect(appUploadFileName('https://x/a/100%25.pdf', null), '100%.pdf');
    expect(appUploadFileName('https://x/a/my%20file.pdf', null), 'my file.pdf');
    expect(appUploadFileName(null, 'local.pdf'), 'local.pdf');
    expect(appUploadFileName(null, null), 'PDF file');
  });

  testWidgets('upload finishing after the block is disposed still reaches the parent',
      (tester) async {
    final t = _FakeTarget();
    String? gotUrl;
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppFileUpload(
          spec: j1(t),
          label: 'Document',
          picker: _FakePicker(_picked('users/u/uploads/7.jpg')),
          onUploaded: (u, f) => gotUrl = u,
        ),
      ),
    ));
    await tester.tap(_choose);
    await tester.pump();
    expect(t.uploaded, hasLength(1));
    // Page closed (e.g. Back on a PageView page) while uploading.
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    t.completer.complete('https://x/late.jpg');
    await tester.pump();
    expect(gotUrl, 'https://x/late.jpg');
    expect(tester.takeException(), isNull);
  });
}
