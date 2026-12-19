// App-wide "No internet" bar (2026-12-19): offline rule, the online check and
// the bar itself. No real network: the server check is faked.

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:race_central/components/network_status_banner.dart';

/// A screen with its own state, to prove it survives the bar appearing.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => setState(() => taps++),
            child: Text('taps $taps'),
          ),
        ),
      );
}

Widget _app(ValueListenable<bool> status) => MaterialApp(
      builder: (context, child) =>
          NetworkStatusBanner(status: status, child: child!),
      home: const _Counter(),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('connectivityIsOffline', () {
    test('no network reported → offline', () {
      expect(connectivityIsOffline(const []), isTrue);
      expect(connectivityIsOffline(const [ConnectivityResult.none]), isTrue);
    });

    test('any network → not offline', () {
      expect(connectivityIsOffline(const [ConnectivityResult.wifi]), isFalse);
      expect(connectivityIsOffline(const [ConnectivityResult.mobile]), isFalse);
      expect(
          connectivityIsOffline(
              const [ConnectivityResult.none, ConnectivityResult.ethernet]),
          isFalse);
    });
  });

  group('NetworkStatus.evaluate', () {
    NetworkStatus status({required bool serverAnswers}) => NetworkStatus(
          reachable: () async => serverAnswers,
          recheckInterval: const Duration(hours: 1),
        );

    test('starts online (no bar at start-up)', () {
      final s = status(serverAnswers: true);
      expect(s.value, isTrue);
      s.dispose();
    });

    test('no network → offline; network + server answers → online', () async {
      final s = status(serverAnswers: true);
      await s.evaluate(const [ConnectivityResult.none]);
      expect(s.value, isFalse);
      await s.evaluate(const [ConnectivityResult.wifi]);
      expect(s.value, isTrue);
      s.dispose();
    });

    test('Wi-Fi without internet (server silent) → offline', () async {
      final s = status(serverAnswers: false);
      await s.evaluate(const [ConnectivityResult.wifi]);
      expect(s.value, isFalse);
      s.dispose();
    });

    test('an older, slower check never overrides a newer result', () async {
      var calls = 0;
      final s = NetworkStatus(
        reachable: () async {
          final call = ++calls;
          // First check is slow and would say offline.
          if (call == 1) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return false;
          }
          return true;
        },
        recheckInterval: const Duration(hours: 1),
      );
      final slow = s.evaluate(const [ConnectivityResult.wifi]);
      await s.evaluate(const [ConnectivityResult.wifi]);
      await slow;
      expect(s.value, isTrue);
      s.dispose();
    });
  });

  group('NetworkStatusBanner', () {
    testWidgets('online: no bar', (tester) async {
      final online = ValueNotifier(true);
      await tester.pumpWidget(_app(online));
      expect(find.text(kOfflineBannerMessage), findsNothing);
      expect(find.text('taps 0'), findsOneWidget);
    });

    testWidgets('offline: bar shown; back online: bar gone', (tester) async {
      final online = ValueNotifier(true);
      await tester.pumpWidget(_app(online));
      online.value = false;
      await tester.pumpAndSettle();
      expect(find.text(kOfflineBannerMessage), findsOneWidget);
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      online.value = true;
      await tester.pumpAndSettle();
      expect(find.text(kOfflineBannerMessage), findsNothing);
    });

    testWidgets('screens keep their state and stay usable while offline',
        (tester) async {
      final online = ValueNotifier(true);
      await tester.pumpWidget(_app(online));
      await tester.tap(find.text('taps 0'));
      await tester.pump();
      online.value = false;
      await tester.pumpAndSettle();
      // Same state, still tappable under the bar.
      expect(find.text('taps 1'), findsOneWidget);
      await tester.tap(find.text('taps 1'));
      await tester.pump();
      online.value = true;
      await tester.pumpAndSettle();
      expect(find.text('taps 2'), findsOneWidget);
    });
  });
}
