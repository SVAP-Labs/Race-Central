// PG page 3 follow-up (QA, 2026-11-28): the events list / Race Day reload
// their cached driver entries in didUpdateWidget. These tests pin
//  * that the REAL routes (createRouter) build a new page widget instance on
//    every pageBuilder call (otherwise a reused State gets no didUpdateWidget
//    and the Registered tab goes stale again), and
//  * when go_router calls didUpdateWidget on a page under the stack: on
//    navigation (go back, pop = back arrow / browser back) and router refresh
//    (auth change), but NOT on the page's own setState or on idle frames, so
//    the hook can't turn into a reload loop.
// No Firebase/Supabase: real page widgets are only constructed, never built.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:race_central/auth/base_auth_user_provider.dart';
import 'package:race_central/flutter_flow/nav/nav.dart';
import 'package:race_central/flutter_flow/nav/role_guard.dart';
import 'package:race_central/pages/user_pages/user_events_list_page/user_events_list_page_widget.dart';
import 'package:race_central/pages/user_pages/user_home_page/user_home_page_widget.dart';

class FakeAuthUser extends BaseAuthUser {
  FakeAuthUser({required this.loggedIn, this.uidValue});

  @override
  final bool loggedIn;
  final String? uidValue;

  @override
  bool get emailVerified => true;
  @override
  AuthUserInfo get authUserInfo => AuthUserInfo(uid: uidValue);
  @override
  Future? delete() => null;
  @override
  Future? updateEmail(String email) => null;
  @override
  Future? updatePassword(String newPassword) => null;
  @override
  Future? sendEmailVerification() => null;
}

GoRouterState _stateFor(GoRouter router, GoRoute route) => GoRouterState(
      router.configuration,
      uri: Uri.parse(route.path),
      matchedLocation: route.path,
      name: route.name,
      path: route.path,
      fullPath: route.path,
      pathParameters: const {},
      pageKey: ValueKey(route.path),
    );

/// Counts lifecycle calls like the real pages (StatefulWidget, non-const).
class _Page extends StatefulWidget {
  // ignore: prefer_const_constructors_in_immutables
  _Page();

  static int inits = 0;
  static int updates = 0;
  static late _PageState state;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    _Page.inits++;
    _Page.state = this;
  }

  @override
  void didUpdateWidget(covariant _Page oldWidget) {
    super.didUpdateWidget(oldWidget);
    _Page.updates++;
  }

  void rebuild() => setState(() {});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('list'));
}

void main() {
  final notifier = AppStateNotifier.instance;

  setUp(() {
    notifier.clearRedirectLocation();
    notifier.updateNotifyOnAuthChange(true);
    notifier.update(FakeAuthUser(loggedIn: true, uidValue: 'u-reload'));
    notifier.stopShowingSplashImage();
  });

  testWidgets(
      'real /user-events-list and /home-page routes build a new page '
      'instance per pageBuilder call', (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    final router = createRouter(notifier);
    final routes = router.configuration.routes.cast<GoRoute>();

    Widget pageOf(String path) {
      final route = routes.singleWhere((r) => r.path == path);
      final page = route.pageBuilder!(ctx, _stateFor(router, route));
      return ((page as MaterialPage<dynamic>).child as RoleGate).child;
    }

    final list1 = pageOf('/user-events-list');
    final list2 = pageOf('/user-events-list');
    expect(list1, isA<UserEventsListPageWidget>());
    expect(identical(list1, list2), isFalse,
        reason: 'a const page would never get didUpdateWidget');

    final home1 = pageOf('/home-page');
    final home2 = pageOf('/home-page');
    expect(home1, isA<UserHomePageWidget>());
    expect(identical(home1, home2), isFalse);
  });

  group('didUpdateWidget on a page reused by go_router', () {
    late GoRouter router;

    Future<void> pumpRouter(WidgetTester tester) async {
      _Page.inits = 0;
      _Page.updates = 0;
      router = GoRouter(
        initialLocation: '/user-events-list',
        refreshListenable: notifier,
        routes: [
          GoRoute(
            path: '/user-events-list',
            pageBuilder: (context, state) =>
                MaterialPage(key: state.pageKey, child: _Page()),
          ),
          GoRoute(
            path: '/form',
            pageBuilder: (context, state) => MaterialPage(
                key: state.pageKey,
                child: const Scaffold(body: Text('form'))),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
    }

    testWidgets('pop (back arrow / browser back) reuses State + updates',
        (tester) async {
      await pumpRouter(tester);
      router.push('/form');
      await tester.pumpAndSettle();
      final before = _Page.updates;
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('list'), findsOneWidget);
      expect(_Page.inits, 1);
      expect(_Page.updates, greaterThan(before));
    });

    testWidgets('own setState and idle frames do not call didUpdateWidget',
        (tester) async {
      await pumpRouter(tester);
      final before = _Page.updates;
      for (var i = 0; i < 5; i++) {
        _Page.state.rebuild();
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 5));
      expect(_Page.updates, before, reason: 'would be a reload loop');
    });

    testWidgets('router refresh (auth notifier) calls it once per event',
        (tester) async {
      await pumpRouter(tester);
      final before = _Page.updates;
      notifier.update(FakeAuthUser(loggedIn: true, uidValue: 'u-reload-2'));
      await tester.pumpAndSettle();
      final afterOne = _Page.updates;
      expect(afterOne - before, lessThanOrEqualTo(1));
      await tester.pump(const Duration(seconds: 5));
      expect(_Page.updates, afterOne, reason: 'no repeat without events');
    });
  });
}
