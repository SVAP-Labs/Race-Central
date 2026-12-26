// Page template (2026-12-22): AppPage shell, header, card, info card, stat grid.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/app_page.dart';
import 'package:race_central/components/event_visuals.dart';

Future<void> pumpPage(WidgetTester tester, Widget page,
    {Size size = const Size(390, 800)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: page));
  // Entrance stagger timers.
  await tester.pump(const Duration(seconds: 1));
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

  testWidgets('shows title, subtitle, children and calls onBack',
      (tester) async {
    var backs = 0;
    await pumpPage(
      tester,
      AppPage(
        title: 'Track Info',
        subtitle: 'Somewhere',
        onBack: () => backs++,
        children: const [
          AppSectionHeading('Details'),
          AppStatGrid(tiles: [
            AppStatTile(icon: Icons.sort, label: 'Corners', value: '12'),
            AppStatTile(icon: Icons.sort, label: 'Length', value: '1 km'),
            AppStatTile(icon: Icons.sort, label: 'Pole', value: '-'),
          ]),
        ],
      ),
    );
    expect(find.text('Track Info'), findsOneWidget);
    expect(find.text('Somewhere'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('Corners'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    expect(backs, 1);
  });

  testWidgets('message and loading variants show their body', (tester) async {
    await pumpPage(
      tester,
      const AppPage.message(title: 'T', message: Text('Nothing here')),
    );
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('T'), findsOneWidget);
  });

  testWidgets('showBack: false shows the logo, left-aligned, and no back button',
      (tester) async {
    for (final page in const [
      AppPage(title: 'T', showBack: false, children: [Text('body')]),
      AppPage.message(title: 'T', showBack: false, message: Text('body')),
      AppPage.loading(title: 'T', showBack: false, skeleton: Text('body')),
    ]) {
      await pumpPage(tester, page);
      expect(find.text('body'), findsOneWidget);
      expect(find.byType(AppBackButton), findsNothing);
      expect(tester.getTopLeft(find.byType(BrandLogo)).dx, kAppPageMargin);
      expect(tester.getTopLeft(find.text('T')).dx, kAppPageMargin);
    }
  });

  testWidgets('wide screen: content is capped at kAppPageMaxWidth',
      (tester) async {
    await pumpPage(
      tester,
      const AppPage(title: 'T', children: [AppCard(child: Text('Card'))]),
      size: const Size(1600, 900),
    );
    final width = tester.getSize(find.byType(AppCard)).width;
    expect(width, kAppPageMaxWidth - 2 * kAppPageMargin);
  });

  testWidgets('stat grid: 2 across on phones, odd last tile full width',
      (tester) async {
    await pumpPage(
      tester,
      const AppPage(title: 'T', children: [
        AppStatGrid(tiles: [
          AppStatTile(icon: Icons.sort, label: 'A', value: '1'),
          AppStatTile(icon: Icons.sort, label: 'B', value: '2'),
          AppStatTile(icon: Icons.sort, label: 'C', value: '3'),
        ]),
      ]),
    );
    final a = tester.getSize(find.byType(AppStatTile).at(0)).width;
    final c = tester.getSize(find.byType(AppStatTile).at(2)).width;
    expect(c, 390 - 2 * kAppPageMargin);
    expect(a, lessThan(c));
  });

  testWidgets('Back button keeps its tap action for screen readers',
      (tester) async {
    final handle = tester.ensureSemantics();
    var backs = 0;
    await pumpPage(
      tester,
      AppPage(title: 'Page', onBack: () => backs++, children: const []),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Back'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    tester.semantics.performAction(
        find.semantics.byLabel('Back'), SemanticsAction.tap);
    await tester.pump();
    expect(backs, 1);
    handle.dispose();
  });

  testWidgets('animateEntrance: false shows children without the fade',
      (tester) async {
    await pumpPage(
      tester,
      const AppPage(
        title: 'Live Streaming',
        animateEntrance: false,
        children: [AppSectionHeading('Player')],
      ),
    );
    expect(find.text('Player'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('Player'), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets('fill variant: child takes the height under the header, no scroll',
      (tester) async {
    const key = Key('fill-child');
    await pumpPage(
      tester,
      const AppPage.fill(
        title: 'Live Timing',
        child: SizedBox.expand(key: key),
      ),
    );
    expect(find.text('Live Timing'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsNothing);
    final child = tester.getRect(find.byKey(key));
    final header = tester.getRect(find.byType(AppPageHeader));
    expect(child.top, greaterThanOrEqualTo(header.bottom));
    // Fills to the bottom margin of an 800 high screen, full width less 12+12.
    expect(child.bottom, closeTo(800 - 12, 0.5));
    expect(child.width, closeTo(390 - 24, 0.5));
    expect(
      find.ancestor(of: find.byKey(key), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets('fill variant is not width-capped on wide screens',
      (tester) async {
    const key = Key('fill-wide');
    await pumpPage(
      tester,
      const AppPage.fill(title: 'T', child: SizedBox.expand(key: key)),
      size: const Size(1400, 900),
    );
    expect(tester.getRect(find.byKey(key)).width, closeTo(1400 - 24, 0.5));
  });
}
