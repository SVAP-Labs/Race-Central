// System back / iOS swipe-back on pages with a BackButtonOverrider.
// The scrutiny forms pass canPop: Navigator.canPop. Dummy pages only.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/custom_code/widgets/back_button_overrider.dart';

void main() {
  late int onBackCalls;

  Widget form({required bool Function(BuildContext) canPop}) => Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              const Text('form'),
              BackButtonOverrider(
                width: 1,
                height: 1,
                canPop: canPop(context),
                onBack: () async => onBackCalls++,
              ),
            ],
          ),
        ),
      );

  Future<void> open(WidgetTester tester, Widget page) async {
    onBackCalls = 0;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(platform: TargetPlatform.iOS),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => page)),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
  }

  Future<void> swipeBack(WidgetTester tester) async {
    await tester.dragFrom(const Offset(5, 300), const Offset(600, 0));
    await tester.pumpAndSettle();
  }

  bool pageBelow(BuildContext c) => Navigator.of(c).canPop();

  testWidgets('form: iOS swipe-back leaves the page, onBack not called',
      (tester) async {
    await open(tester, form(canPop: pageBelow));
    await swipeBack(tester);
    expect(find.text('form'), findsNothing);
    expect(onBackCalls, 0);
  });

  testWidgets('form: system back leaves the page', (tester) async {
    await open(tester, form(canPop: pageBelow));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('form'), findsNothing);
    expect(onBackCalls, 0);
  });

  testWidgets('no page below: onBack runs', (tester) async {
    onBackCalls = 0;
    await tester.pumpWidget(MaterialApp(home: form(canPop: pageBelow)));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
    expect(onBackCalls, 1);
  });

  testWidgets('default (other pages): back stays blocked, onBack runs',
      (tester) async {
    await open(tester, form(canPop: (_) => false));
    await swipeBack(tester);
    expect(find.text('form'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('form'), findsOneWidget);
    expect(onBackCalls, 1);
  });
}
