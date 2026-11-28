// PG page 3 step 2 (QA, 2026-11-28): AppNavBar layout on small phones, wide
// web and with a home indicator; selected-tab semantics.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_nav_bar.dart';
import 'package:race_central/components/status_chip.dart';
import 'package:race_central/components/app_message.dart';

final _tabs = [
  AppNavTab(icon: Icons.event_note_sharp, label: 'Events', onSelect: (_) {}),
  AppNavTab(icon: Icons.emoji_events_rounded, label: 'Race', onSelect: (_) {}),
  AppNavTab(icon: Icons.person, label: 'Profile', onSelect: (_) {}),
];

/// Mirrors the driver pages: SafeArea body, Stack with the bar aligned to the
/// bottom over the content (which ends with a 100 px spacer).
Widget _page({double textScale = 1.0, EdgeInsets padding = EdgeInsets.zero}) =>
    MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            padding: padding,
            viewPadding: padding,
          ),
          child: Scaffold(
            body: SafeArea(
              child: Stack(
                children: [
                  const SizedBox.expand(),
                  Align(
                    alignment: const AlignmentDirectional(0.0, 1.0),
                    child: AppNavBar(tabs: _tabs, currentIndex: 0),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

Future<void> _setView(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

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

  testWidgets('360 px phone: 3 tabs fit, bar stays within the 100 px spacer',
      (tester) async {
    const view = Size(360, 740);
    await _setView(tester, view);
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final bar = tester.getRect(find.descendant(
        of: find.byType(AppNavBar), matching: find.byType(Container)).first);
    expect(view.height - bar.top, lessThanOrEqualTo(100.0));
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('iPhone home indicator (34 px) is consumed by the page SafeArea',
      (tester) async {
    const view = Size(390, 844);
    await _setView(tester, view);
    await tester.pumpWidget(
        _page(padding: const EdgeInsets.only(top: 47, bottom: 34)));
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.descendant(
        of: find.byType(AppNavBar), matching: find.byType(Container)).first);
    // Bar bottom sits above the indicator, and its top is within 100 px of
    // the SafeArea bottom (content spacer).
    expect(bar.bottom, lessThanOrEqualTo(view.height - 34));
    expect((view.height - 34) - bar.top, lessThanOrEqualTo(100.0));
  });

  testWidgets('large text (1.3x) on 320 px: no overflow', (tester) async {
    await _setView(tester, const Size(320, 640));
    await tester.pumpWidget(_page(textScale: 1.3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('wide web: bar capped at 560 px and centred', (tester) async {
    const view = Size(1600, 900);
    await _setView(tester, view);
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.descendant(
        of: find.byType(AppNavBar), matching: find.byType(Container)).first);
    expect(bar.width, lessThanOrEqualTo(560.0));
    expect(bar.center.dx, closeTo(view.width / 2, 0.5));
  });

  testWidgets('selected tab is announced as selected', (tester) async {
    await _setView(tester, const Size(360, 740));
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    final events = tester.getSemantics(find.text('Events'));
    final race = tester.getSemantics(find.text('Race'));
    // ignore: deprecated_member_use
    expect(events.hasFlag(SemanticsFlag.isSelected), isTrue);
    // ignore: deprecated_member_use
    expect(race.hasFlag(SemanticsFlag.isSelected), isFalse);
    handle.dispose();
  });

  testWidgets('approved chip label on a narrow card wraps, no overflow',
      (tester) async {
    await _setView(tester, const Size(360, 740));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 180,
            child: Align(
              alignment: const AlignmentDirectional(1.0, 0.0),
              child: StatusChip(
                type: AppMessageType.success,
                icon: Icons.verified_rounded,
                label: 'Approved — Go to Race Day',
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
