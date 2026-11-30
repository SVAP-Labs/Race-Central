// A3 (2026-11-30): Delete Account confirm + password dialogs
// (lib/auth/account_delete_flow.dart). Widget-only, no Firebase calls.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/auth/account_delete.dart';
import 'package:race_central/auth/account_delete_flow.dart';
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

  group('confirm dialog', () {
    testWidgets('shows the kept-records text; delete button in theme error',
        (tester) async {
      final ctx = await _pumpHost(tester);
      bool? result;
      showAccountDeleteConfirmDialog(ctx).then((r) => result = r);
      await tester.pumpAndSettle();

      expect(find.text(kAccountDeleteConfirmTitle), findsOneWidget);
      expect(find.text(kAccountDeleteConfirmMessage), findsOneWidget);
      final deleteText = tester.widget<Text>(find.text('Delete account'));
      expect(deleteText.style?.color, FlutterFlowTheme.of(ctx).error);

      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('Cancel returns false', (tester) async {
      final ctx = await _pumpHost(tester);
      bool? result;
      showAccountDeleteConfirmDialog(ctx).then((r) => result = r);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });

  group('password dialog', () {
    testWidgets('empty password shows the field error and stays open',
        (tester) async {
      final ctx = await _pumpHost(tester);
      String? result = 'unset';
      showAccountDeletePasswordDialog(ctx, email: 'a@b.com')
          .then((r) => result = r);
      await tester.pumpAndSettle();
      expect(find.textContaining('a@b.com'), findsOneWidget);

      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(find.text(kAccountDeletePasswordRequired), findsOneWidget);
      expect(result, 'unset');
    });

    testWidgets('returns the entered password', (tester) async {
      final ctx = await _pumpHost(tester);
      String? result;
      showAccountDeletePasswordDialog(ctx).then((r) => result = r);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'pw123');
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      expect(result, 'pw123');
    });

    testWidgets('Cancel returns null', (tester) async {
      final ctx = await _pumpHost(tester);
      String? result = 'unset';
      showAccountDeletePasswordDialog(ctx).then((r) => result = r);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, isNull);
    });
  });
}
