import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Shared motion tokens and helpers (design-system.md, "Motion").
///
/// Motion is light and purposeful: every duration is under 300 ms, nothing
/// loops forever, and every animation is skipped when the platform asks for
/// reduced motion ([reduceMotion]).
class AppMotion {
  AppMotion._();

  /// Press feedback, small fades.
  static const Duration fast = Duration(milliseconds: 120);

  /// Default for entrances, message icons and page transitions.
  static const Duration normal = Duration(milliseconds: 200);

  /// Largest allowed duration (still below 300 ms).
  static const Duration slow = Duration(milliseconds: 280);

  /// Entering / appearing.
  static const Curve enter = Curves.easeOutCubic;

  /// Moving between two states.
  static const Curve standard = Curves.easeInOut;

  /// Pressed scale of buttons.
  static const double pressedScale = 0.97;

  /// Delay between list items in a first-time entrance.
  static const Duration listStep = Duration(milliseconds: 30);

  /// Only the first items of a list animate in.
  static const int listMaxAnimated = 8;
}

/// Default page transition for every route: quick fade plus a small upward
/// slide (200 ms in, 120 ms out). Skipped (instant) when motion is reduced.
/// iOS keeps the native Cupertino slide so the swipe-back gesture still works.
class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Duration get transitionDuration => AppMotion.normal;

  @override
  Duration get reverseTransitionDuration => AppMotion.fast;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion(context)) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.enter,
      reverseCurve: Curves.easeIn,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Theme entry for [AppPageTransitionsBuilder] (iOS stays Cupertino).
const PageTransitionsTheme appPageTransitionsTheme = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: AppPageTransitionsBuilder(),
    TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
    TargetPlatform.linux: AppPageTransitionsBuilder(),
    TargetPlatform.macOS: AppPageTransitionsBuilder(),
    TargetPlatform.windows: AppPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
  },
);

/// True when the user or platform asked for reduced motion; new animations
/// must then be skipped (zero duration / no effect).
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Duration to use for [d]: zero when motion is reduced.
Duration motionDuration(BuildContext context, Duration d) =>
    reduceMotion(context) ? Duration.zero : d;

/// Entrance and feedback helpers built on flutter_animate. All of them play
/// once (never loop) and return the widget unchanged when motion is reduced.
extension AppMotionWidget on Widget {
  /// Quick fade + small upward slide, played once when the widget first
  /// builds. Only the first [AppMotion.listMaxAnimated] [index]es animate; the
  /// stagger is [AppMotion.listStep] per item.
  Widget listEntrance(BuildContext context, int index) {
    if (reduceMotion(context) || index >= AppMotion.listMaxAnimated) {
      return this;
    }
    return animate(
      delay: AppMotion.listStep * index,
    )
        .fadeIn(duration: AppMotion.normal, curve: AppMotion.enter)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: AppMotion.normal,
          curve: AppMotion.enter,
        );
  }

  /// Success tick: small scale pop (0.6 -> 1.0), once.
  Widget successPop(BuildContext context) {
    if (reduceMotion(context)) {
      return this;
    }
    return animate()
        .scale(
          begin: const Offset(0.6, 0.6),
          end: const Offset(1, 1),
          duration: AppMotion.slow,
          curve: Curves.easeOutBack,
        )
        .fadeIn(duration: AppMotion.fast);
  }

  /// Error shake: short horizontal wiggle, once.
  Widget errorShake(BuildContext context) {
    if (reduceMotion(context)) {
      return this;
    }
    return animate().shake(
      hz: 4,
      offset: const Offset(0.06, 0),
      rotation: 0,
      duration: AppMotion.slow,
      curve: AppMotion.standard,
    );
  }
}
