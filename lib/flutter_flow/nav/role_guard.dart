import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/schema/enums/enums.dart';

/// Role guard for routes (task R1).
///
/// go_router's `redirect` runs before the Firestore user document (and so the
/// role) is loaded after login / browser refresh, so the role check cannot live
/// there without breaking deep links. Instead [FFRoute] wraps role-restricted
/// pages in a [RoleGate], which waits for the role, then either shows the page
/// or sends the user to '/' (the splash screen routes them to their own home).

/// Pure decision: may a user with [role] open a route restricted to
/// [allowedRoles]? `null` [allowedRoles] means "any logged-in user".
/// A user without a role is never allowed on a role-restricted route.
bool isRoleAllowed(Set<UserRole>? allowedRoles, UserRole? role) {
  if (allowedRoles == null) {
    return true;
  }
  if (role == null) {
    return false;
  }
  return allowedRoles.contains(role);
}

/// Where the gate reads the signed-in user's role from. Injectable so tests
/// can fake it without Firebase.
class UserRoleSource {
  const UserRoleSource({
    required this.isLoaded,
    required this.currentRole,
    required this.changes,
  });

  /// True once the user document has been loaded.
  final bool Function() isLoaded;

  /// The role from the loaded user document (may be null).
  final UserRole? Function() currentRole;

  /// Emits whenever the user document may have changed.
  final Stream<Object?> changes;

  /// Default source: the Firestore user document kept up to date by
  /// `authenticatedUserStream` (see `lib/auth/firebase_auth/auth_util.dart`).
  static UserRoleSource firestore() => UserRoleSource(
        isLoaded: () => currentUserDocument != null,
        currentRole: () => currentUserDocument?.role,
        changes: authenticatedUserStream,
      );
}

/// Test hook: when set, [RoleGate]s built without an explicit `source` use
/// this instead of the Firestore source.
@visibleForTesting
UserRoleSource? debugRoleSourceOverride;

/// How long the gate waits for the user document before treating the role as
/// unknown (e.g. the Firestore user document does not exist).
const kRoleGateLoadTimeout = Duration(seconds: 10);

/// Waits until [source] has loaded the user document. Completes `true` as soon
/// as it is loaded (immediately if it already is), or `false` after [timeout].
Future<bool> waitForUserLoaded(
  UserRoleSource source, {
  Duration timeout = kRoleGateLoadTimeout,
}) async {
  if (source.isLoaded()) {
    return true;
  }
  final loaded = Completer<bool>();
  final sub = source.changes.listen((_) {
    if (!loaded.isCompleted && source.isLoaded()) {
      loaded.complete(true);
    }
  });
  final timer = Timer(timeout, () {
    if (!loaded.isCompleted) {
      loaded.complete(source.isLoaded());
    }
  });
  try {
    return await loaded.future;
  } finally {
    timer.cancel();
    await sub.cancel();
  }
}

void _goToSplash(BuildContext context) => GoRouter.of(context).go('/');

/// Shows [child] only when the signed-in user's role is in [allowedRoles].
///
/// - Role already loaded: decides immediately (no extra frame).
/// - Role still loading: shows [loading] until the user document arrives
///   (or [timeout] passes, then the role counts as unknown).
/// - Allowed: shows [child]; the decision is final for this page instance.
/// - Not allowed (including no role): calls [onDenied] once, after the
///   frame (default: go to '/', where the splash screen routes by role).
class RoleGate extends StatefulWidget {
  const RoleGate({
    super.key,
    required this.allowedRoles,
    required this.child,
    required this.loading,
    this.source,
    this.onDenied,
    this.timeout = kRoleGateLoadTimeout,
  });

  final Set<UserRole>? allowedRoles;
  final Widget child;
  final Widget loading;
  final UserRoleSource? source;
  final void Function(BuildContext context)? onDenied;
  final Duration timeout;

  @override
  State<RoleGate> createState() => _RoleGateState();
}

enum _GateState { loading, allowed, denied }

class _RoleGateState extends State<RoleGate> {
  late final UserRoleSource _source;
  StreamSubscription<Object?>? _sub;
  Timer? _timer;
  _GateState _state = _GateState.loading;

  @override
  void initState() {
    super.initState();
    _source =
        widget.source ?? debugRoleSourceOverride ?? UserRoleSource.firestore();
    if (widget.allowedRoles == null) {
      _state = _GateState.allowed;
      return;
    }
    if (_source.isLoaded()) {
      _decide();
      return;
    }
    _sub = _source.changes.listen((_) {
      if (_state == _GateState.loading && _source.isLoaded()) {
        setState(_decide);
      }
    });
    _timer = Timer(widget.timeout, () {
      if (_state == _GateState.loading && mounted) {
        setState(_decide);
      }
    });
  }

  void _decide() {
    _stopWaiting();
    final role = _source.isLoaded() ? _source.currentRole() : null;
    if (isRoleAllowed(widget.allowedRoles, role)) {
      _state = _GateState.allowed;
    } else {
      _state = _GateState.denied;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        (widget.onDenied ?? _goToSplash)(context);
      });
    }
  }

  void _stopWaiting() {
    _sub?.cancel();
    _sub = null;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stopWaiting();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _state == _GateState.allowed ? widget.child : widget.loading;
}
