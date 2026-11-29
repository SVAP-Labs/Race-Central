// SH2 / H3 review (QA, 2026-11-29): what `await context.pushNamed(form)`
// inside an FFButtonWidget does on the hub when the user leaves the form.
//
// Pins go_router 12.1.3 mechanics with GoRouter.optionURLReflectsImperativeAPIs
// = true (as in lib/main.dart):
//  * back arrow / system back (pop) completes the push future -> reload runs,
//    button leaves its loading state;
//  * WEB BROWSER BACK (route information pushed by the browser, i.e.
//    setNewRoutePath) restores the previous stack with the same page keys, so
//    the hub State is reused, but the push future is NEVER completed: code
//    after the await never runs and the FFButtonWidget stays in its loading
//    spinner (taps ignored) until the page is left.
// The hub no longer awaits the push (B2 fix): `HubFormLauncher` pushes
// fire-and-forget and the page reloads both when the push future completes
// and in didUpdateWidget. The "fixed hub" group pins that this handler shape
// never leaves the button loading and still reloads after browser back.
// No Firebase / Supabase: dummy pages only.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/flutter_flow/flutter_flow_widgets.dart';
import 'package:race_central/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/hub_form_launcher.dart';

int _reloads = 0;
int _hubInits = 0;
int _opens = 0;
late HubFormLauncher _launcher;

/// OLD pattern: awaited push inside the button handler.
class _Hub extends StatefulWidget {
  // ignore: prefer_const_constructors_in_immutables
  _Hub();

  @override
  State<_Hub> createState() => _HubState();
}

class _HubState extends State<_Hub> {
  @override
  void initState() {
    super.initState();
    _hubInits++;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: FFButtonWidget(
            onPressed: () async {
              await context.push('/form');
              _reloads++;
            },
            text: 'Driver Scrutiny',
            options: const FFButtonOptions(height: 40, width: 200),
          ),
        ),
      );
}

/// Same shape as the fixed hub (`_openForm` + didUpdateWidget reload).
class _NewHub extends StatefulWidget {
  // ignore: prefer_const_constructors_in_immutables
  _NewHub();

  @override
  State<_NewHub> createState() => _NewHubState();
}

class _NewHubState extends State<_NewHub> {
  final launcher = HubFormLauncher();

  @override
  void initState() {
    super.initState();
    _hubInits++;
    _launcher = launcher;
  }

  @override
  void didUpdateWidget(covariant _NewHub oldWidget) {
    super.didUpdateWidget(oldWidget);
    launcher.end();
    _reloads++;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: FFButtonWidget(
            onPressed: () async {
              if (!launcher.tryBegin()) {
                return;
              }
              // Stand-in for the category lookup.
              await Future<void>.delayed(const Duration(milliseconds: 10));
              if (!mounted) {
                launcher.end();
                return;
              }
              _opens++;
              launcher.pushThen(() => context.push('/form'), () {
                if (mounted) {
                  _reloads++;
                }
              });
            },
            text: 'Driver Scrutiny',
            options: const FFButtonOptions(height: 40, width: 200),
          ),
        ),
      );
}

late GoRouter _router;

Future<void> _pump(WidgetTester tester, {bool fixed = false}) async {
  _reloads = 0;
  _hubInits = 0;
  _opens = 0;
  _router = GoRouter(
    initialLocation: '/hub',
    routes: [
      GoRoute(path: '/hub', builder: (_, __) => fixed ? _NewHub() : _Hub()),
      GoRoute(
        path: '/form',
        builder: (_, __) => const Scaffold(body: Text('form')),
      ),
    ],
  );
  addTearDown(_router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: _router));
  await tester.pumpAndSettle();
}

Future<void> _openForm(WidgetTester tester) async {
  await tester.tap(find.text('Driver Scrutiny'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  // The fixed hub pushes after an async lookup: give the router a few frames.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.text('form'), findsOneWidget);
}

/// Records the history entries the router reports to the browser.
List<Map<Object?, Object?>> _recordHistory(WidgetTester tester) {
  final reported = <Map<Object?, Object?>>[];
  tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.navigation, (call) async {
    if (call.method == 'routeInformationUpdated') {
      reported.add(call.arguments as Map<Object?, Object?>);
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.navigation, null));
  return reported;
}

/// Web browser BACK to [entry]: the engine pushes that history entry back.
Future<void> _browserBack(
    WidgetTester tester, Map<Object?, Object?> entry) async {
  final uri = (entry['uri'] ?? entry['location']) as String;
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    SystemChannels.navigation.codec.encodeMethodCall(
      MethodCall('pushRouteInformation', {
        'location': uri,
        'state': entry['state'],
      }),
    ),
    (_) {},
  );
  await tester.pump();
  // (pumpAndSettle would time out with the old pattern: spinner never stops.)
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late bool previousFlag;
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    previousFlag = GoRouter.optionURLReflectsImperativeAPIs;
    GoRouter.optionURLReflectsImperativeAPIs = true;
  });
  tearDownAll(() => GoRouter.optionURLReflectsImperativeAPIs = previousFlag);

  testWidgets('pop (back arrow / system back) completes the awaited push',
      (tester) async {
    await _pump(tester);
    await _openForm(tester);

    _router.pop();
    await tester.pumpAndSettle();

    expect(find.text('Driver Scrutiny'), findsOneWidget);
    expect(_reloads, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
      'OLD awaited-push pattern, web browser back: hub State reused, push '
      'future never completes, button stuck loading', (tester) async {
    final reported = _recordHistory(tester);

    await _pump(tester);
    expect(reported, isNotEmpty);
    final hubEntry = reported.last;
    await _openForm(tester);
    expect(reported.last['uri'] ?? reported.last['location'], contains('/form'),
        reason: 'push is reflected in the URL');

    await _browserBack(tester, hubEntry);
    expect(
        _router.routerDelegate.currentConfiguration.matches
            .map((m) => m.matchedLocation),
        ['/hub']);

    expect(find.text('form'), findsNothing);
    expect(_hubInits, 1, reason: 'hub State is reused');
    expect(_reloads, 0, reason: 'code after `await push` never runs');
    expect(find.byType(CircularProgressIndicator), findsOneWidget,
        reason: 'FFButtonWidget still in its loading state');
    expect(find.text('Driver Scrutiny'), findsNothing);
  });

  group('fixed hub (HubFormLauncher + didUpdateWidget, B2)', () {
    testWidgets('pop: reload runs, button not loading, can open again',
        (tester) async {
      await _pump(tester, fixed: true);
      await _openForm(tester);
      expect(_opens, 1);

      _router.pop();
      await tester.pumpAndSettle();

      expect(find.text('Driver Scrutiny'), findsOneWidget);
      expect(_reloads, greaterThanOrEqualTo(1));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_launcher.isBusy, isFalse);

      await _openForm(tester);
      expect(_opens, 2);
    });

    testWidgets(
        'web browser back: button NOT stuck loading, reload via '
        'didUpdateWidget, form can be opened again', (tester) async {
      final reported = _recordHistory(tester);
      await _pump(tester, fixed: true);
      final hubEntry = reported.last;
      await _openForm(tester);
      final reloadsBeforeBack = _reloads;

      await _browserBack(tester, hubEntry);
      await tester.pumpAndSettle(); // settles: no endless spinner

      expect(find.text('form'), findsNothing);
      expect(_hubInits, 1, reason: 'hub State is reused');
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Driver Scrutiny'), findsOneWidget);
      expect(_reloads, greaterThan(reloadsBeforeBack),
          reason: 'didUpdateWidget reloads the list');
      expect(_launcher.isBusy, isFalse);

      await _openForm(tester);
      expect(_opens, 2);
    });

    testWidgets('double tap opens only one form', (tester) async {
      await _pump(tester, fixed: true);
      await tester.tap(find.text('Driver Scrutiny'));
      await tester.tap(find.text('Driver Scrutiny'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(_opens, 1);
      expect(find.text('form'), findsOneWidget);
    });
  });

  group('HubFormLauncher', () {
    test('tryBegin blocks until end', () {
      final l = HubFormLauncher();
      expect(l.tryBegin(), isTrue);
      expect(l.tryBegin(), isFalse);
      l.end();
      expect(l.tryBegin(), isTrue);
    });

    test('pushThen: ends and calls onReturn when the push completes', () async {
      final l = HubFormLauncher()..tryBegin();
      var returned = 0;
      l.pushThen(() async => null, () => returned++);
      await Future<void>.delayed(Duration.zero);
      expect(returned, 1);
      expect(l.isBusy, isFalse);
    });

    test('pushThen: a failing push still ends and calls onReturn', () async {
      final l = HubFormLauncher()..tryBegin();
      var returned = 0;
      l.pushThen(
          () => Future<Object?>.error(StateError('x')), () => returned++);
      await Future<void>.delayed(Duration.zero);
      expect(returned, 1);
      expect(l.isBusy, isFalse);
    });
  });
}
