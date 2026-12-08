import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '/flutter_flow/app_motion.dart';

/// Save-button success tick (design-system.md, "Motion").
///
/// Create one per form (`final _saveTick = AppSuccessTick();`), pass it to
/// `FFButtonWidget(successTick: _saveTick)`, call [show] after a save really
/// succeeded, and `dispose()` it with the page. The button shows a check for
/// [duration] and then its normal label. Never delays anything.
class AppSuccessTick extends ChangeNotifier {
  AppSuccessTick({this.duration = const Duration(seconds: 1)});

  /// How long the tick stays.
  final Duration duration;

  Timer? _timer;
  bool _showing = false;
  bool _disposed = false;

  /// True while the tick is visible.
  bool get showing => _showing;

  /// Shows the tick now (restarts the timer when already showing). No-op after
  /// [dispose].
  void show() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(duration, hide);
    if (!_showing) {
      _showing = true;
      notifyListeners();
    }
  }

  /// Hides the tick immediately.
  void hide() {
    _timer?.cancel();
    _timer = null;
    if (_disposed || !_showing) return;
    _showing = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}

/// Wraps a field or section so [revealFirstProblem] can shake it. Horizontal
/// offset only (a paint-time transform: layout never changes), once, 280 ms,
/// skipped when motion is reduced.
///
/// Use a typed key: `final _nameKey = GlobalKey<AppShakeTargetState>();`.
class AppShakeTarget extends StatefulWidget {
  const AppShakeTarget({super.key, required this.child});

  final Widget child;

  @override
  State<AppShakeTarget> createState() => AppShakeTargetState();
}

class AppShakeTargetState extends State<AppShakeTarget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  );

  /// Plays one shake (nothing when motion is reduced).
  void shake() {
    if (!mounted || reduceMotion(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        // Two full swings, fading out; exactly 0 at both ends.
        final dx = math.sin(t * math.pi * 4) * 6 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Refused-save feedback: scrolls the first problem into view and shakes it
/// (plus any [alsoShake] targets). Call it right next to the existing refusal
/// message; it never changes validation, messages, focus or data.
///
/// - Scroll uses [AppMotion.normal] (a jump when motion is reduced), alignment
///   0.1 so the target sits near the top.
/// - A target that is not built (no context, e.g. far down a lazy list) is
///   skipped silently; if the first one is not built nothing scrolls.
/// - The shake plays after the scroll finishes.
Future<void> revealFirstProblem(
  GlobalKey<AppShakeTargetState> target, {
  Iterable<GlobalKey<AppShakeTargetState>> alsoShake = const [],
}) async {
  final ctx = target.currentContext;
  if (ctx != null && ctx.mounted) {
    final position = Scrollable.maybeOf(ctx)?.position;
    if (position != null) {
      await Scrollable.ensureVisible(
        ctx,
        alignment: 0.1,
        duration: motionDuration(ctx, AppMotion.normal),
        curve: AppMotion.enter,
      );
    }
  }
  target.currentState?.shake();
  for (final k in alsoShake) {
    k.currentState?.shake();
  }
}

/// Convenience for a whole form: [targets] in form order, [hasProblem] says
/// which currently fail. Scrolls to the first failing one and shakes them all.
/// No-op when none fail.
Future<void> revealProblems(
  List<GlobalKey<AppShakeTargetState>> targets, {
  required bool Function(GlobalKey<AppShakeTargetState> target) hasProblem,
}) {
  final failing = targets.where(hasProblem).toList();
  if (failing.isEmpty) return Future.value();
  return revealFirstProblem(failing.first, alsoShake: failing.skip(1));
}
