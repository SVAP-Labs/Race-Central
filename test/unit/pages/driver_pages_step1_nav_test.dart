// PG page 3 step 1 review (2026-11-28): nav bar tab mapping (go vs push,
// current tab inert) and the go_router page-reuse behaviour that decides
// whether a page-level cache (DriverEntriesLoader) survives `go` back.
// No Firebase/Supabase: dummy pages registered under the real route names.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/pages/components/driver_nav_bar/driver_nav_bar_widget.dart';
import 'package:race_central/pages/components/scruitneer_nav_bar/scruitneer_nav_bar_widget.dart';

/// Router with dummy pages under the real route names/paths; [bar] is shown
/// on the start page.
GoRouter buildRouter(String start, Widget bar) {
  GoRoute r(String name, String path, {Widget? child}) => GoRoute(
        name: name,
        path: path,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: Scaffold(body: Column(children: [Text('page:$path'), if (child != null) child])),
        ),
      );
  return GoRouter(
    initialLocation: start,
    routes: [
      r('userEventsListPage', '/user-events-list',
          child: start == '/user-events-list' ? bar : null),
      r('userHomePage', '/home-page',
          child: start == '/home-page' ? bar : null),
      r('userProfilePage', '/userProfilePage'),
      r('scruitneerLanding', '/scruitneerLandingPage',
          child: start == '/scruitneerLandingPage' ? bar : null),
      r('sealingSearch', '/sealing-search',
          child: start == '/sealing-search' ? bar : null),
    ],
  );
}

int stackDepth(GoRouter router) =>
    router.routerDelegate.currentConfiguration.matches.length;

String location(GoRouter router) =>
    router.routerDelegate.currentConfiguration.matches.last.matchedLocation;

Future<GoRouter> pumpRouter(
    WidgetTester tester, String start, Widget bar) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = buildRouter(start, bar);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  await tester.pumpAndSettle();
  return router;
}

class _CountingPage extends StatefulWidget {
  const _CountingPage();
  static int inits = 0;
  static int builds = 0;
  static int updates = 0;
  @override
  State<_CountingPage> createState() => _CountingPageState();
}

class _CountingPageState extends State<_CountingPage> {
  @override
  void initState() {
    super.initState();
    _CountingPage.inits++;
  }

  @override
  void didUpdateWidget(covariant _CountingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _CountingPage.updates++;
  }

  @override
  Widget build(BuildContext context) {
    _CountingPage.builds++;
    return const Scaffold(body: Text('list'));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  void ignoreFontErrors() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('GoogleFonts') ||
          details.exceptionAsString().contains('google_fonts')) {
        return;
      }
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);
  }

  group('DriverNavBarWidget', () {
    testWidgets('Events tab on the events list does nothing', (tester) async {
      ignoreFontErrors();
      final router = await pumpRouter(tester, '/user-events-list',
          const DriverNavBarWidget(current: DriverTab.events));
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();
      expect(location(router), '/user-events-list');
      expect(stackDepth(router), 1);
    });

    testWidgets('Race tab switches with go (no stacking)', (tester) async {
      ignoreFontErrors();
      final router = await pumpRouter(tester, '/user-events-list',
          const DriverNavBarWidget(current: DriverTab.events));
      await tester.tap(find.text('Race'));
      await tester.pumpAndSettle();
      expect(location(router), '/home-page');
      expect(stackDepth(router), 1);
    });

    testWidgets('on Race Day: Race inert, Events goes, Profile pushes',
        (tester) async {
      ignoreFontErrors();
      final router = await pumpRouter(
          tester, '/home-page', const DriverNavBarWidget(current: DriverTab.race));
      await tester.tap(find.text('Race'));
      await tester.pumpAndSettle();
      expect(location(router), '/home-page');

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(location(router), '/userProfilePage');
      expect(stackDepth(router), 2, reason: 'Profile is pushed (back arrow)');
    });

    testWidgets('Events from Race Day replaces the stack', (tester) async {
      ignoreFontErrors();
      final router = await pumpRouter(
          tester, '/home-page', const DriverNavBarWidget(current: DriverTab.race));
      await tester.tap(find.text('Events'));
      await tester.pumpAndSettle();
      expect(location(router), '/user-events-list');
      expect(stackDepth(router), 1);
    });
  });

  group('ScruitneerNavBarWidget', () {
    testWidgets('Scrutiny tab on landing does nothing; Sealing goes',
        (tester) async {
      ignoreFontErrors();
      final router = await pumpRouter(tester, '/scruitneerLandingPage',
          const ScruitneerNavBarWidget(current: ScrutineerTab.scrutiny));
      await tester.tap(find.text('Scrutiny'));
      await tester.pumpAndSettle();
      expect(location(router), '/scruitneerLandingPage');

      await tester.tap(find.text('Sealing'));
      await tester.pumpAndSettle();
      expect(location(router), '/sealing-search');
      expect(stackDepth(router), 1);
    });

    testWidgets('on sealing search: Sealing inert, Scrutiny goes, Profile pushes',
        (tester) async {
      ignoreFontErrors();
      final router = await pumpRouter(tester, '/sealing-search',
          const ScruitneerNavBarWidget(current: ScrutineerTab.sealing));
      await tester.tap(find.text('Sealing'));
      await tester.pumpAndSettle();
      expect(location(router), '/sealing-search');

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(stackDepth(router), 2);
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Scrutiny'));
      await tester.pumpAndSettle();
      expect(location(router), '/scruitneerLandingPage');
      expect(stackDepth(router), 1);
    });
  });

  // Pins the go_router 12 mechanics behind a review finding: the events list
  // pushes a registration form ("Continue Registration"), and the form's
  // submit/back does `goNamed(userEventsListPage)`. The list page keeps the
  // SAME State (same pageKey), so anything cached in its model (the new
  // DriverEntriesLoader) is NOT reloaded; before step 1 the registrations
  // FutureBuilder re-queried on that rebuild.
  testWidgets('go back to a page under a pushed page reuses its State',
      (tester) async {
    _CountingPage.inits = 0;
    _CountingPage.builds = 0;
    final router = GoRouter(
      initialLocation: '/user-events-list',
      routes: [
        GoRoute(
          path: '/user-events-list',
          pageBuilder: (context, state) =>
              MaterialPage(key: state.pageKey, child: const _CountingPage()),
        ),
        GoRoute(
          path: '/iame-registration',
          pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey, child: const Scaffold(body: Text('form'))),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    router.push('/iame-registration');
    await tester.pumpAndSettle();
    router.go('/user-events-list');
    await tester.pumpAndSettle();

    expect(find.text('list'), findsOneWidget);
    expect(_CountingPage.inits, 1, reason: 'State (and model cache) kept');
  });

  // Real routes build the page non-const (nav.dart), so a reused State gets
  // didUpdateWidget, where the events list / Race Day drop their cached
  // entries (QA blocking finding 2026-11-28).
  testWidgets('go back to a reused page calls didUpdateWidget (reload hook)',
      (tester) async {
    _CountingPage.inits = 0;
    _CountingPage.updates = 0;
    final router = GoRouter(
      initialLocation: '/user-events-list',
      routes: [
        GoRoute(
          path: '/user-events-list',
          // ignore: prefer_const_constructors
          pageBuilder: (context, state) =>
              MaterialPage(key: state.pageKey, child: _CountingPage()),
        ),
        GoRoute(
          path: '/iame-registration',
          pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey, child: const Scaffold(body: Text('form'))),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final updatesBefore = _CountingPage.updates;
    router.push('/iame-registration');
    await tester.pumpAndSettle();
    router.go('/user-events-list');
    await tester.pumpAndSettle();

    expect(_CountingPage.inits, 1);
    expect(_CountingPage.updates, greaterThan(updatesBefore));
  });
}
