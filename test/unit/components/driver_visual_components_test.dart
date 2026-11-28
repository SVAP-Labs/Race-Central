// PG page 3 step 2 (2026-11-28): shared empty state, status chip, nav bar look.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_empty_state.dart';
import 'package:race_central/components/app_message.dart';
import 'package:race_central/components/app_nav_bar.dart';
import 'package:race_central/components/status_chip.dart';
import 'package:race_central/flutter_flow/flutter_flow_theme.dart';

Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(home: Scaffold(body: Stack(children: [child]))));

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('GoogleFonts') ||
          details.exceptionAsString().contains('google_fonts')) {
        return;
      }
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
  });

  testWidgets('AppEmptyState shows icon, title and message, no image',
      (tester) async {
    await pump(
      tester,
      const AppEmptyState(
        icon: Icons.sports_score_rounded,
        title: 'No race yet',
        message: 'Once an organiser approves your registration…',
      ),
    );
    expect(find.byIcon(Icons.sports_score_rounded), findsOneWidget);
    expect(find.text('No race yet'), findsOneWidget);
    expect(find.textContaining('approves your registration'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  group('StatusChip', () {
    testWidgets('with onTap: tappable, chevron shown', (tester) async {
      var taps = 0;
      await pump(
        tester,
        StatusChip(
          type: AppMessageType.success,
          icon: Icons.verified_rounded,
          label: 'Approved — Go to Race Day',
          onTap: () => taps++,
        ),
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      await tester.tap(find.text('Approved — Go to Race Day'));
      expect(taps, 1);
    });

    testWidgets('without onTap: plain label, nothing to tap', (tester) async {
      await pump(
        tester,
        const StatusChip(
          type: AppMessageType.error,
          icon: Icons.block_rounded,
          label: 'Rejected / Withdrawn',
        ),
      );
      expect(find.text('Rejected / Withdrawn'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('accent follows type (theme success / error)', (tester) async {
      await pump(
        tester,
        const StatusChip(
          type: AppMessageType.error,
          icon: Icons.block_rounded,
          label: 'x',
        ),
      );
      final ctx = tester.element(find.byType(StatusChip));
      final icon = tester.widget<Icon>(find.byIcon(Icons.block_rounded));
      expect(icon.color, FlutterFlowTheme.of(ctx).error);
    });
  });

  testWidgets('AppNavBar: open tab has gold pill and blue icon, others grey',
      (tester) async {
    AppNavTab tab(String label, IconData icon) =>
        AppNavTab(icon: icon, label: label, onSelect: (_) {});
    await pump(
      tester,
      AppNavBar(
        tabs: [
          tab('Events', Icons.event_note_sharp),
          tab('Race', Icons.emoji_events_rounded),
        ],
        currentIndex: 1,
      ),
    );
    final ctx = tester.element(find.byType(AppNavBar));
    final theme = FlutterFlowTheme.of(ctx);
    expect(tester.widget<Icon>(find.byIcon(Icons.emoji_events_rounded)).color,
        theme.tertiary);
    expect(tester.widget<Icon>(find.byIcon(Icons.event_note_sharp)).color,
        theme.secondaryText);
    final pills = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((c) => (c.decoration as BoxDecoration).color)
        .toList();
    expect(pills, [Colors.transparent, theme.primary]);
  });
}
