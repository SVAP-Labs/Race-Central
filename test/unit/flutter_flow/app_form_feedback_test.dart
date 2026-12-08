import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/flutter_flow/app_form_feedback.dart';
import 'package:race_central/flutter_flow/flutter_flow_widgets.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(body: child),
      ),
    );

Widget _button(AppSuccessTick? tick, VoidCallback onPressed) => Center(
      child: FFButtonWidget(
        text: 'Save',
        onPressed: onPressed,
        successTick: tick,
        showLoadingIndicator: false,
        options: const FFButtonOptions(
          width: 200,
          height: 48,
          textStyle: TextStyle(color: Colors.black, fontSize: 16),
        ),
      ),
    );

void main() {
  group('AppSuccessTick on FFButtonWidget', () {
    testWidgets('shows a check for ~1 s then the label again', (tester) async {
      final tick = AppSuccessTick();
      addTearDown(tick.dispose);
      await tester.pumpWidget(_app(_button(tick, () {})));
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      final size = tester.getSize(find.byType(ElevatedButton));

      tick.show();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(ElevatedButton)), size);

      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('tapping during the tick calls onPressed once',
        (tester) async {
      final tick = AppSuccessTick();
      addTearDown(tick.dispose);
      var taps = 0;
      await tester.pumpWidget(_app(_button(tick, () => taps++)));
      tick.show();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(taps, 1);
    });

    testWidgets('no successTick: button has no check and works',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(_button(null, () => taps++)));
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      await tester.tap(find.byType(ElevatedButton));
      expect(taps, 1);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('disposing the button mid-tick is safe', (tester) async {
      final tick = AppSuccessTick();
      await tester.pumpWidget(_app(_button(tick, () {})));
      tick.show();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump(const Duration(seconds: 2));
      tick.dispose();
      expect(tester.takeException(), isNull);
    });

    testWidgets('disposing the controller mid-tick cancels the timer',
        (tester) async {
      final tick = AppSuccessTick();
      tick.show();
      tick.dispose();
      tick.show(); // no-op after dispose
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduce motion still shows the tick', (tester) async {
      final tick = AppSuccessTick();
      addTearDown(tick.dispose);
      await tester.pumpWidget(_app(_button(tick, () {}), reduce: true));
      tick.show();
      await tester.pump();
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.byIcon(Icons.check_rounded), findsNothing);
    });
  });

  group('revealFirstProblem', () {
    late GlobalKey<AppShakeTargetState> target;
    late GlobalKey<AppShakeTargetState> other;
    late ScrollController controller;
    late WidgetTester tester0;
    setUp(() {
      target = GlobalKey<AppShakeTargetState>();
      other = GlobalKey<AppShakeTargetState>();
      controller = ScrollController();
    });
    tearDown(() => controller.dispose());

    Widget form({bool reduce = false}) => _app(
          SingleChildScrollView(
            controller: controller,
            child: Column(
              children: [
                const SizedBox(height: 2000),
                AppShakeTarget(
                  key: target,
                  child: const SizedBox(height: 50, child: Text('field')),
                ),
                const SizedBox(height: 1000),
                AppShakeTarget(
                  key: other,
                  child: const SizedBox(height: 50, child: Text('other')),
                ),
                const SizedBox(height: 1000),
              ],
            ),
          ),
          reduce: reduce,
        );

    double dx() => tester0
        .widget<Transform>(find
            .descendant(
              of: find.byKey(target),
              matching: find.byType(Transform),
            )
            .first)
        .transform
        .getTranslation()
        .x;

    testWidgets('scrolls a far target into view and shakes once',
        (tester) async {
      tester0 = tester;
      await tester.pumpWidget(form());
      expect(controller.offset, 0);

      final f = revealFirstProblem(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.offset, greaterThan(1000));
      final box = tester.getRect(find.text('field'));
      expect(box.top, lessThan(150));

      // Shake plays and ends at rest.
      var moved = false;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 15));
        if (dx().abs() > 0.01) moved = true;
      }
      await f;
      expect(moved, isTrue);
      await tester.pump(const Duration(milliseconds: 400));
      expect(dx(), 0);
    });

    testWidgets('reduce motion jumps and does not shake', (tester) async {
      tester0 = tester;
      await tester.pumpWidget(form(reduce: true));
      final f = revealFirstProblem(target);
      await tester.pump();
      await f;
      expect(controller.offset, greaterThan(1000));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 30));
        expect(dx(), 0);
      }
    });

    testWidgets('unmounted key is a no-op', (tester) async {
      tester0 = tester;
      await tester.pumpWidget(_app(const SizedBox()));
      await revealFirstProblem(GlobalKey<AppShakeTargetState>());
      expect(tester.takeException(), isNull);
    });

    testWidgets('revealProblems picks the first failing target',
        (tester) async {
      tester0 = tester;
      await tester.pumpWidget(form(reduce: true));
      await revealProblems([target, other], hasProblem: (k) => k == other);
      await tester.pump();
      expect(controller.offset, greaterThan(2000));
      await revealProblems([target, other], hasProblem: (_) => false);
    });
  });
}
