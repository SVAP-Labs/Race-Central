// QA pins (2026-12-09): AppShakeTarget is layout-neutral (paint transform
// only) and a reveal inside a horizontal PageView (MECO/IAME/JK entry forms,
// tyre-lot tabs) never leaves the page misaligned.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/app_form_feedback.dart';

void main() {
  testWidgets('wrapping keeps size and position, before/during/after shake',
      (tester) async {
    final key = GlobalKey<AppShakeTargetState>();
    const childKey = Key('child');
    Widget row({required bool wrap}) => MaterialApp(
          home: Scaffold(
            body: Row(children: [
              const SizedBox(width: 40),
              Expanded(
                child: wrap
                    ? AppShakeTarget(
                        key: key,
                        child: const SizedBox(key: childKey, height: 48))
                    : const SizedBox(key: childKey, height: 48),
              ),
              const SizedBox(width: 40),
            ]),
          ),
        );

    await tester.pumpWidget(row(wrap: false));
    final plainRect = tester.getRect(find.byKey(childKey));

    await tester.pumpWidget(row(wrap: true));
    expect(tester.getRect(find.byKey(childKey)), plainRect);
    // Layout size is unchanged while shaking (only paint moves).
    key.currentState!.shake();
    await tester.pump(const Duration(milliseconds: 70));
    expect(tester.getSize(find.byKey(childKey)), plainRect.size);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(childKey)), plainRect);
  });

  for (final lockedSwipe in [false, true]) {
    testWidgets(
        'reveal in a PageView page scrolls vertically only '
        '(NeverScrollable=$lockedSwipe)', (tester) async {
      final pc = PageController(initialPage: 1);
      final key = GlobalKey<AppShakeTargetState>();
      final vc = ScrollController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PageView(
            controller: pc,
            physics:
                lockedSwipe ? const NeverScrollableScrollPhysics() : null,
            children: [
              const SizedBox(),
              SingleChildScrollView(
                controller: vc,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(children: [
                    const SizedBox(height: 1500),
                    AppShakeTarget(
                        key: key,
                        child: const SizedBox(height: 50, width: 300)),
                    const SizedBox(height: 500),
                  ]),
                ),
              ),
              const SizedBox(),
            ],
          ),
        ),
      ));
      final pageStart = pc.position.pixels;
      final done = revealFirstProblem(key);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(pc.position.pixels, pageStart);
      }
      await tester.pumpAndSettle();
      await done;
      expect(pc.page, 1.0);
      expect(vc.offset, greaterThan(1000));
    });
  }
}
