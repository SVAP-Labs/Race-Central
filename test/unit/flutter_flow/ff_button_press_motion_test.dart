import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/components/app_skeleton.dart';
import 'package:race_central/flutter_flow/flutter_flow_widgets.dart';
import 'package:race_central/pages/user_pages/function_pages/event_info_helpers.dart';

/// Pins the motion pass (2026-12-08): the FFButtonWidget press scale must not
/// change taps, disabled buttons or layout; EventInfoLoading skeleton/spinner.
Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: Center(child: child)),
      ),
    );

FFButtonWidget _button(VoidCallback? onPressed,
        {bool showLoadingIndicator = true}) =>
    FFButtonWidget(
      text: 'Save',
      onPressed: onPressed,
      showLoadingIndicator: showLoadingIndicator,
      options: const FFButtonOptions(width: 160.0, height: 44.0),
    );

void main() {
  for (final loadingIndicator in [true, false]) {
    testWidgets(
        'tap fires onPressed exactly once (showLoadingIndicator: '
        '$loadingIndicator)', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
          _host(_button(() => taps++, showLoadingIndicator: loadingIndicator)));
      await tester.tap(find.byType(FFButtonWidget));
      await tester.pumpAndSettle();
      expect(taps, 1);
      await tester.tap(find.byType(FFButtonWidget));
      await tester.pumpAndSettle();
      expect(taps, 2);
    });
  }

  testWidgets('pressed scale is visual only and resets on release',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(_button(() => taps++)));
    final sizeBefore = tester.getSize(find.byType(FFButtonWidget));
    expect(sizeBefore, const Size(160.0, 44.0));

    final gesture = await tester
        .startGesture(tester.getCenter(find.byType(FFButtonWidget)));
    await tester.pumpAndSettle();
    final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale));
    expect(scale.scale, lessThan(1.0));
    // Layout size is unchanged while pressed (transform only).
    expect(tester.getSize(find.byType(FFButtonWidget)), sizeBefore);
    expect(taps, 0, reason: 'onPressed fires on release, not on down');

    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
  });

  testWidgets('async onPressed: second tap while loading is ignored',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(FFButtonWidget(
      text: 'Save',
      onPressed: () async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 500));
      },
      options: const FFButtonOptions(width: 160.0, height: 44.0),
    )));
    await tester.tap(find.byType(FFButtonWidget));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(FFButtonWidget));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('disabled button: never scales, same size, no tap',
      (tester) async {
    await tester.pumpWidget(_host(_button(null)));
    final g = await tester
        .startGesture(tester.getCenter(find.byType(FFButtonWidget)));
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(FFButtonWidget)), const Size(160, 44));
    await tester.tap(find.byType(FFButtonWidget), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduce motion: never scales, tap still works', (tester) async {
    var taps = 0;
    await tester
        .pumpWidget(_host(_button(() => taps++), disableAnimations: true));
    final g = await tester
        .startGesture(tester.getCenter(find.byType(FFButtonWidget)));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1.0);
    await g.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    taps = 0;
    await tester.tap(find.byType(FFButtonWidget));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('EventInfoLoading: skeleton by default, spinner when off',
      (tester) async {
    await tester.pumpWidget(_host(
        const SizedBox(width: 400, height: 800, child: EventInfoLoading())));
    expect(find.byType(AppSkeletonList), findsOneWidget);
    expect(find.byType(SpinKitWave), findsNothing);
    // Replace it: the looping shimmer must be disposed with the skeleton.
    await tester.pumpWidget(_host(const SizedBox(
        width: 400, height: 800, child: EventInfoLoading(skeleton: false))));
    expect(find.byType(AppSkeletonList), findsNothing);
    expect(find.byType(SpinKitWave), findsOneWidget);
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pumpAndSettle();
  });
}
