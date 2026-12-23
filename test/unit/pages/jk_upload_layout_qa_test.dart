// QA (UP1 step 3+4, 2026-12-23): JK J1 ID proof / J2 insurance PDF blocks on
// small phones, large text and web-width; source sheet at large text.
// Fake picker / target only (never Firebase/Supabase).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_file_upload.dart';
import 'package:race_central/components/app_file_upload_presets.dart';
import 'package:race_central/flutter_flow/upload_data.dart';

class _NoPick extends AppFilePicker {
  const _NoPick();
  @override
  Future<SelectedFile?> pick(BuildContext context, AppPickRules rules,
          {String? storageFolderPath}) async =>
      null;
}

class _NoTarget extends UploadTarget {
  const _NoTarget();
  @override
  String? get folder => null;
  @override
  Future<String?> upload(SelectedFile file) async => null;
}

AppUploadSpec _noInline(AppUploadSpec s) => AppUploadSpec(
      id: s.id,
      kind: s.kind,
      pick: s.pick,
      target: const _NoTarget(),
      buttonLabel: s.buttonLabel,
      removeLabel: s.removeLabel,
      messages: s.messages,
      emptyValues: s.emptyValues,
      // No inline PDF viewer (it would download); the tile still shows.
      preview: s.kind == AppFileKind.pdf ? const AppUploadPreview() : s.preview,
      replaceNotice: s.replaceNotice,
    );

Future<void> _pumpBlock(
  WidgetTester tester, {
  required AppUploadSpec spec,
  required String? url,
  required Size size,
  double textScale = 1.0,
  bool locked = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            // JK page body padding is ~16 each side inside a card.
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: AppFileUpload(
              spec: _noInline(spec),
              url: url,
              locked: locked,
              accentColor: const Color(0xFFC9A227),
              picker: const _NoPick(),
              onRemove: () {},
            ),
          ),
        ),
      ),
    ),
  ));
  await tester.pump();
}

final _choose = find.byKey(const ValueKey('appFileUploadChoose'));
final _remove = find.byKey(const ValueKey('appFileUploadRemove'));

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

  const cases = <(String, Size, double)>[
    ('320 phone 1x', Size(320, 640), 1.0),
    ('320 phone 2x text', Size(320, 640), 2.0),
    ('360 phone 1.5x text', Size(360, 740), 1.5),
    ('web 1280', Size(1280, 800), 1.0),
  ];

  for (final (name, size, scale) in cases) {
    testWidgets('J1 with a file, Choose + Remove fit: $name', (tester) async {
      await _pumpBlock(tester,
          spec: kJkIdProofUpload,
          url: 'https://x/id.png',
          size: size,
          textScale: scale);
      expect(tester.takeException(), isNull);
      expect(_choose, findsOneWidget);
      expect(_remove, findsOneWidget);
      expect(find.text('Remove ID Proof'), findsOneWidget);
      expect(tester.getSize(_choose).height, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(_remove).height, greaterThanOrEqualTo(48.0));
      // Both buttons stay on screen horizontally.
      expect(tester.getRect(_choose).right, lessThanOrEqualTo(size.width));
      expect(tester.getRect(_remove).right, lessThanOrEqualTo(size.width));
    });

    testWidgets('J2 with a PDF, tile + buttons fit: $name', (tester) async {
      await _pumpBlock(tester,
          spec: kJkInsurancePdfUpload,
          url: 'https://sb/storage/v1/object/public/jk_bucket/05_insurance_pdfs/1700000000000000.pdf',
          size: size,
          textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('appFileUploadPdf')), findsOneWidget);
      expect(find.text('Remove PDF'), findsOneWidget);
      expect(tester.getRect(_remove).right, lessThanOrEqualTo(size.width));
    });
  }

  testWidgets('J1/J2 locked: file shown, no buttons, no overflow at 2x',
      (tester) async {
    await _pumpBlock(tester,
        spec: kJkIdProofUpload,
        url: 'https://x/id.png',
        size: const Size(320, 640),
        textScale: 2.0,
        locked: true);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('appFileUploadImage')), findsOneWidget);
    expect(_choose, findsNothing);
    expect(_remove, findsNothing);

    await _pumpBlock(tester,
        spec: kJkInsurancePdfUpload,
        url: 'NA',
        size: const Size(320, 640),
        textScale: 2.0,
        locked: true);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('appFileUploadNone')), findsOneWidget);
    expect(_choose, findsNothing);
  });

  testWidgets('J1 null ID proof (no profile proof) shows the empty box',
      (tester) async {
    // HEAD crashed here (`psIdProofUrl!` when null); builder deviation.
    await _pumpBlock(tester,
        spec: kJkIdProofUpload, url: null, size: const Size(360, 740));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('appFileUploadEmpty')), findsOneWidget);
    expect(_remove, findsNothing);
  });

  testWidgets('source sheet at 320 / 2x text: buttons fit, 48 dp',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2.0)),
          child: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppMediaSourceSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (final key in ['appMediaSourceGallery', 'appMediaSourceCamera']) {
      final f = find.byKey(ValueKey(key));
      expect(f, findsOneWidget, reason: key);
      expect(tester.getSize(f).height, greaterThanOrEqualTo(48.0));
      expect(tester.getRect(f).right, lessThanOrEqualTo(320.0));
    }
  });
}
