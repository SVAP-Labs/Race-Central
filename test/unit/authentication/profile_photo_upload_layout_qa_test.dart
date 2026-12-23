// QA (UP1 step 1+2, 2026-12-23): the profile photo block as the two profile
// screens mount it (Align > Padding(0,12,0,32) > AppFileUpload, no onRemove,
// url = new upload else stored photo). Fake picker + fake target only (never
// Firebase/Supabase). Checks small phone + 2x text layout, 48 dp button, no
// Remove / replace warning, cancel keeps the photo, upload replaces it.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';
import 'package:race_central/flutter_flow/upload_data.dart';

final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

class _FakePicker extends AppFilePicker {
  _FakePicker(this.result);
  final SelectedFile? result;
  int calls = 0;

  @override
  Future<SelectedFile?> pick(BuildContext context, AppPickRules rules,
      {String? storageFolderPath}) async {
    calls++;
    return result;
  }
}

class _FakeTarget extends UploadTarget {
  _FakeTarget(this.url);
  final String? url;
  int uploads = 0;

  @override
  String? get folder => null;

  @override
  Future<String?> upload(SelectedFile file) async {
    uploads++;
    return url;
  }
}

AppUploadSpec _withTarget(AppUploadSpec s, UploadTarget target) =>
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
    );

/// Mirrors the screen: model field + stored photo, same url rule as Save.
class _ProfileHost extends StatefulWidget {
  const _ProfileHost(
      {required this.spec, required this.picker, required this.stored});
  final AppUploadSpec spec;
  final AppFilePicker picker;
  final String stored;

  @override
  State<_ProfileHost> createState() => _ProfileHostState();
}

class _ProfileHostState extends State<_ProfileHost> {
  String uploadedUrl = '';
  int callbacks = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              Align(
                alignment: const AlignmentDirectional(0.0, -1.0),
                child: Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(0.0, 12.0, 0.0, 32.0),
                  child: AppFileUpload(
                    spec: widget.spec,
                    url: uploadedUrl != '' ? uploadedUrl : widget.stored,
                    picker: widget.picker,
                    onUploaded: (url, file) => setState(() {
                      callbacks++;
                      uploadedUrl = url;
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

final _choose = find.byKey(const ValueKey('appFileUploadChoose'));
final _remove = find.byKey(const ValueKey('appFileUploadRemove'));

Future<_ProfileHostState> _pump(WidgetTester tester, _ProfileHost host,
    {Size size = const Size(320, 640), double textScale = 1.0}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
          size: size, textScaler: TextScaler.linear(textScale)),
      child: host,
    ),
  ));
  await tester.pump();
  return tester.state<_ProfileHostState>(find.byType(_ProfileHost));
}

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

  for (final preset in [kEditProfilePhotoUpload, kCreateProfilePhotoUpload]) {
    group('${preset.id} profile photo block', () {
      for (final (label, size, scale) in [
        ('320 wide, 2x text', const Size(320, 640), 2.0),
        ('web 1280 wide', const Size(1280, 800), 1.0),
      ]) {
        testWidgets('$label: no overflow, 48dp button, no Remove',
            (tester) async {
          await _pump(
              tester,
              _ProfileHost(
                  spec: _withTarget(preset, _FakeTarget(null)),
                  picker: _FakePicker(null),
                  stored: 'https://x/stored.jpg'),
              size: size,
              textScale: scale);
          expect(tester.takeException(), isNull);
          expect(find.byKey(const ValueKey('net:https://x/stored.jpg')),
              findsOneWidget);
          expect(tester.getSize(_choose).height, greaterThanOrEqualTo(48.0));
          expect(_remove, findsNothing);
          expect(find.textContaining('delete'), findsNothing);
          expect(find.textContaining('replace'), findsNothing);
        });
      }

      testWidgets('no stored photo: person placeholder', (tester) async {
        await _pump(
            tester,
            _ProfileHost(
                spec: _withTarget(preset, _FakeTarget(null)),
                picker: _FakePicker(null),
                stored: ''));
        expect(find.byKey(const ValueKey('appFileUploadEmpty')),
            findsOneWidget);
        expect(find.byIcon(Icons.person), findsOneWidget);
      });

      testWidgets('cancel keeps the stored photo, no upload, no callback',
          (tester) async {
        final target = _FakeTarget('https://x/new.jpg');
        final picker = _FakePicker(null);
        final host = await _pump(
            tester,
            _ProfileHost(
                spec: _withTarget(preset, target),
                picker: picker,
                stored: 'https://x/stored.jpg'));
        await tester.tap(_choose);
        await tester.pump();
        expect(picker.calls, 1);
        expect(target.uploads, 0);
        expect(host.callbacks, 0);
        expect(host.uploadedUrl, '');
        expect(find.byKey(const ValueKey('net:https://x/stored.jpg')),
            findsOneWidget);
      });

      testWidgets('upload sets the field once and shows the new photo',
          (tester) async {
        final target = _FakeTarget('https://x/new.jpg');
        final host = await _pump(
            tester,
            _ProfileHost(
                spec: _withTarget(preset, target),
                picker: _FakePicker(SelectedFile(
                    storagePath: 'users/u/uploads/1.jpg',
                    bytes: _png,
                    originalFilename: '1.jpg')),
                stored: 'https://x/stored.jpg'));
        await tester.tap(_choose);
        await tester.pump();
        await tester.pump();
        expect(target.uploads, 1);
        expect(host.callbacks, 1);
        expect(host.uploadedUrl, 'https://x/new.jpg');
        expect(find.byKey(const ValueKey('net:https://x/new.jpg')),
            findsOneWidget);
        expect(_remove, findsNothing);
        // Let the success SnackBar finish.
        await tester.pump(const Duration(seconds: 6));
        await tester.pump(const Duration(seconds: 1));
      });
    });
  }
}
