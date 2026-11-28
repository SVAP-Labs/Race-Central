// Widget tests for showAppMessage (lib/components/app_message.dart), the styled
// feedback message added in PG page 2 (2026-11-28). No backend involved.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_message.dart';
import 'package:race_central/flutter_flow/flutter_flow_theme.dart';

Future<BuildContext> _pumpHost(WidgetTester tester) async {
  late BuildContext ctx;
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(builder: (context) {
        ctx = context;
        return const SizedBox.expand();
      }),
    ),
  ));
  return ctx;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final cases = <AppMessageType, IconData>{
    AppMessageType.error: Icons.error_outline_rounded,
    AppMessageType.success: Icons.check_circle_outline_rounded,
    AppMessageType.info: Icons.info_outline_rounded,
  };

  for (final entry in cases.entries) {
    testWidgets('${entry.key.name}: floating card with icon and text',
        (tester) async {
      final ctx = await _pumpHost(tester);
      showAppMessage(ctx, 'Hello ${entry.key.name}', type: entry.key);
      await tester.pumpAndSettle();

      expect(find.text('Hello ${entry.key.name}'), findsOneWidget);
      final snack = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snack.behavior, SnackBarBehavior.floating);
      final theme = FlutterFlowTheme.of(ctx);
      expect(snack.backgroundColor, theme.secondaryBackground);

      final icon = tester.widget<Icon>(find.byIcon(entry.value));
      final expectedAccent = switch (entry.key) {
        AppMessageType.error => theme.error,
        AppMessageType.success => theme.success,
        AppMessageType.info => theme.tertiary,
      };
      expect(icon.color, expectedAccent, reason: 'accent from theme tokens');
    });
  }

  testWidgets('default type is error', (tester) async {
    final ctx = await _pumpHost(tester);
    showAppMessage(ctx, 'Oops');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });

  testWidgets('a new message replaces the current one', (tester) async {
    final ctx = await _pumpHost(tester);
    showAppMessage(ctx, 'First');
    await tester.pumpAndSettle();
    showAppMessage(ctx, 'Second', type: AppMessageType.success);
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('no ScaffoldMessenger: does nothing, no throw', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Builder(builder: (context) {
        ctx = context;
        return const SizedBox();
      }),
    ));
    showAppMessage(ctx, 'Nowhere');
    await tester.pump();
    expect(find.text('Nowhere'), findsNothing);
  });

  testWidgets('message disappears after its duration', (tester) async {
    final ctx = await _pumpHost(tester);
    showAppMessage(ctx, 'Short', duration: const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Short'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Short'), findsNothing);
  });
}
