// App-wide "No internet" bar (user 2026-12-19). Scrutiny happens at tracks
// with weak signal: the bar tells users the connection is gone BEFORE a save
// fails. It only says offline (no "weak network" meter: that can't be
// measured reliably); slow saves still show their own error messages.
//
// Shown once for the whole app from MaterialApp.router's `builder`
// (main.dart), above every screen; it never blocks the screen and keeps the
// screens' state (the widget tree under it never changes shape).
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';

const kOfflineBannerMessage =
    "No internet connection. Changes can't be saved until it's back.";

/// True when the platform reports no network at all.
bool connectivityIsOffline(List<ConnectivityResult> results) =>
    results.isEmpty || results.every((r) => r == ConnectivityResult.none);

/// Whether the app is online (`value`), for the bar. Starts as online so the
/// bar never flashes at start-up.
class NetworkStatus extends ValueNotifier<bool> {
  NetworkStatus({
    Connectivity? connectivity,
    Future<bool> Function()? reachable,
    this.recheckInterval = const Duration(seconds: 10),
  })  : _connectivity = connectivity ?? Connectivity(),
        _reachable = reachable ?? _serverReachable,
        super(true);

  static final instance = NetworkStatus();

  final Connectivity _connectivity;
  final Future<bool> Function() _reachable;
  final Duration recheckInterval;

  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _recheck;
  int _run = 0;
  bool _started = false;

  /// Starts listening (once). Never throws.
  void start() {
    if (_started) {
      return;
    }
    _started = true;
    try {
      _sub = _connectivity.onConnectivityChanged.listen(
        evaluate,
        onError: (_) {},
      );
      unawaited(_checkNow());
    } catch (_) {
      // No connectivity support: keep "online" (no bar), never block.
    }
  }

  Future<void> _checkNow() async {
    try {
      await evaluate(await _connectivity.checkConnectivity());
    } catch (_) {}
  }

  /// No network → offline at once. A network → online only if the server
  /// answers (Wi-Fi without internet stays offline). While offline it checks
  /// again every [recheckInterval].
  @visibleForTesting
  Future<void> evaluate(List<ConnectivityResult> results) async {
    final run = ++_run;
    final online = !connectivityIsOffline(results) && await _reachable();
    if (run != _run) {
      return; // a newer change has already been handled
    }
    value = online;
    if (online) {
      _recheck?.cancel();
      _recheck = null;
    } else {
      _recheck ??= Timer.periodic(recheckInterval, (_) => _checkNow());
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recheck?.cancel();
    super.dispose();
  }
}

/// Any answer from the app's Supabase server (even "not allowed") means the
/// internet works. The web trusts the browser's own online flag (no request).
Future<bool> _serverReachable() async {
  if (kIsWeb) {
    return true;
  }
  try {
    final uri = Uri.parse(SupaFlow.client.rest.url);
    await http.head(uri).timeout(const Duration(seconds: 8));
    return true;
  } on TimeoutException {
    return false;
  } catch (e) {
    // A network error means offline; anything else (e.g. Supabase not
    // initialised) must not show the bar.
    return e is! http.ClientException;
  }
}

/// Wraps the whole app: shows the bar at the top while offline.
class NetworkStatusBanner extends StatelessWidget {
  const NetworkStatusBanner({super.key, required this.child, this.status});

  final Widget child;

  /// Online flag; defaults to [NetworkStatus.instance] (tests pass their own).
  final ValueListenable<bool>? status;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: status ?? NetworkStatus.instance,
      child: child,
      builder: (context, online, child) => Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: online
                ? const SizedBox(width: double.infinity)
                : const _OfflineBar(),
          ),
          // Same shape online and offline, so screens keep their state; the
          // bar takes the status-bar space while it is shown.
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: !online,
              child: child!,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBar extends StatelessWidget {
  const _OfflineBar();

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Semantics(
      liveRegion: true,
      child: Material(
        color: theme.warning,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.wifi_off_rounded,
                    color: theme.primaryText, size: 18.0),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    kOfflineBannerMessage,
                    style: theme.bodySmall.override(
                      color: theme.primaryText,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
