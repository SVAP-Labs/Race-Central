// 2026-12-03: events without a cover image crashed the scrutineer landing
// ("Unexpected null value"). EventCoverImage shows a themed placeholder for a
// missing / unloadable image. Layout checked inside a replica of the landing
// list (SingleChildScrollView > Column > Center > ConstrainedBox(600) >
// shrink-wrapped ListView > Card > Column). No network: flutter_test answers
// every HTTP request with 400, which exercises the errorBuilder.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/components/event_cover_image.dart';

Widget landingReplica(Widget cover) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600.0),
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
                    child: ListView.separated(
                      primary: false,
                      shrinkWrap: true,
                      itemCount: 2,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (_, __) => Card(
                        child: Column(
                          mainAxisSize: MainAxisSize.max,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12.0),
                              child: cover,
                            ),
                            const Text('Event'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

void main() {
  Future<void> setSize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  for (final url in <String?>[null, '', '   ']) {
    testWidgets('no cover image ($url) -> 16:9 placeholder, no crash',
        (tester) async {
      await setSize(tester, const Size(1200, 1600));
      await tester.pumpWidget(landingReplica(EventCoverImage(url: url)));
      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.flag_rounded), findsNWidgets(2));
      final box = tester.getSize(find.byType(AspectRatio).first);
      // Desktop: card width capped by the 600 px box (minus padding/margin).
      expect(box.width, lessThanOrEqualTo(568.0));
      expect(box.width, greaterThan(500.0));
      expect(box.height, closeTo(box.width * 9 / 16, 0.5));
    });
  }

  testWidgets('phone width: placeholder spans the card', (tester) async {
    await setSize(tester, const Size(360, 800));
    await tester.pumpWidget(landingReplica(const EventCoverImage(url: null)));
    expect(tester.takeException(), isNull);
    final box = tester.getSize(find.byType(AspectRatio).first);
    expect(box.width, greaterThan(300.0));
    expect(box.width, lessThanOrEqualTo(328.0));
  });

  testWidgets('image that fails to load -> placeholder', (tester) async {
    await setSize(tester, const Size(1200, 1600));
    await tester.pumpWidget(landingReplica(
        const EventCoverImage(url: 'https://example.invalid/cover.png')));
    expect(find.byType(Image), findsNWidgets(2));
    // Let the (fake, 400) HTTP load fail and the errorBuilder run.
    await tester.runAsync(() => Future<void>.delayed(
        const Duration(milliseconds: 200)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.flag_rounded), findsNWidgets(2));
  });

  testWidgets('fixed height (event details 180 px) keeps that height',
      (tester) async {
    await setSize(tester, const Size(400, 800));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          EventCoverImage(
              url: null, width: 380, height: 180.0, fit: BoxFit.fill),
        ]),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.byType(AspectRatio), findsNothing);
    expect(tester.getSize(find.byType(Container).last),
        const Size(380, 180));
  });
}
