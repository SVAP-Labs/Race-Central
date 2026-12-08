import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/components/app_skeleton.dart';
import 'package:race_central/flutter_flow/app_motion.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    );

void main() {
  setUp(() => Animate.restartOnHotReload = false);

  test('all durations are below 300 ms', () {
    for (final d in [AppMotion.fast, AppMotion.normal, AppMotion.slow]) {
      expect(d.inMilliseconds, lessThan(300));
    }
    expect(AppMotion.fast, lessThan(AppMotion.normal));
    expect(AppMotion.normal, lessThan(AppMotion.slow));
    expect(AppMotion.pressedScale, inExclusiveRange(0.9, 1.0));
  });

  testWidgets('reduceMotion follows MediaQuery.disableAnimations',
      (tester) async {
    late bool value;
    await tester.pumpWidget(_host(
      Builder(builder: (c) {
        value = reduceMotion(c);
        return const SizedBox();
      }),
      disableAnimations: true,
    ));
    expect(value, isTrue);
    await tester.pumpWidget(_host(
      Builder(builder: (c) {
        value = reduceMotion(c);
        return const SizedBox();
      }),
    ));
    expect(value, isFalse);
  });

  testWidgets('listEntrance animates early items only, once, and settles',
      (tester) async {
    await tester.pumpWidget(_host(Builder(
      builder: (c) => Column(children: [
        const Text('a').listEntrance(c, 0),
        const Text('b').listEntrance(c, AppMotion.listMaxAnimated),
      ]),
    )));
    expect(find.byType(Animate), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('a'), findsOneWidget);
  });

  testWidgets('entrance, pop and shake are skipped when motion is reduced',
      (tester) async {
    await tester.pumpWidget(_host(
      Builder(
        builder: (c) => Column(children: [
          const Text('a').listEntrance(c, 0),
          const Icon(Icons.check).successPop(c),
          const Icon(Icons.error).errorShake(c),
        ]),
      ),
      disableAnimations: true,
    ));
    expect(find.byType(Animate), findsNothing);
  });

  testWidgets('success pop and error shake settle (no loop)', (tester) async {
    await tester.pumpWidget(_host(
      Builder(
        builder: (c) => Column(children: [
          const Icon(Icons.check).successPop(c),
          const Icon(Icons.error).errorShake(c),
        ]),
      ),
    ));
    expect(find.byType(Animate), findsNWidgets(2));
    await tester.pumpAndSettle();
  });

  testWidgets('skeleton shimmer only runs when motion is allowed',
      (tester) async {
    await tester.pumpWidget(_host(const AppSkeletonList(rows: 2)));
    expect(find.byType(Animate), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(
        _host(const AppSkeletonList(rows: 2), disableAnimations: true));
    expect(find.byType(Animate), findsNothing);
    expect(find.byType(AppSkeletonRow), findsNWidgets(2));
  });
}
