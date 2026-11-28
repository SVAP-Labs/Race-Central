// Widget tests for pull-to-refresh on the Scrutineer home (2026-11-28).
//
// No Firebase / Supabase: with no signed-in user `currentUserUid` is '' and
// `scrutineerEvents('')` returns [] before touching SupaFlow, so the page shows
// its empty state and a refresh reloads the (empty) list without any backend.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/pages/scruitneer_pages/scruitneer_landing/scruitneer_landing_widget.dart';

const _emptyText = 'No events to scrutinise yet.';

Future<void> _pumpPage(WidgetTester tester) async {
  await tester.pumpWidget(
    const MaterialApp(home: ScruitneerLandingWidget()),
  );
  // Future from initState resolves, then the post-frame safeSetState.
  await tester.pump();
  await tester.pump();
}

Future<void> _pullDown(WidgetTester tester, PointerDeviceKind kind) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.textContaining(_emptyText)),
    kind: kind,
  );
  for (var i = 0; i < 10; i++) {
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pump();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  // GoogleFonts reports missing bundled fonts asynchronously; ignore only that.
  void ignoreFontErrors() {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('GoogleFonts') || msg.contains('google_fonts')) return;
      original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
  }

  testWidgets('empty list: page wraps list in a RefreshIndicator',
      (tester) async {
    ignoreFontErrors();
    await _pumpPage(tester);

    expect(find.textContaining(_emptyText), findsOneWidget);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    final scroll =
        tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
    expect(scroll.physics, isA<AlwaysScrollableScrollPhysics>());
  });

  for (final kind in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('pull down with ${kind.name} refreshes without page spinner',
        (tester) async {
      ignoreFontErrors();
      await _pumpPage(tester);

      await _pullDown(tester, kind);
      // Refresh indicator is showing (refresh started).
      expect(find.byType(RefreshProgressIndicator), findsOneWidget);

      // Step through the refresh; the full-page SpinKitWave must never appear.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(SpinKitWave), findsNothing);
      }
      await tester.pumpAndSettle();

      expect(find.byType(RefreshProgressIndicator), findsNothing);
      expect(find.textContaining(_emptyText), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing); // no error path
    });
  }
}
