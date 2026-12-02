/// Unsaved-changes warning of the 8 scrutiny forms (user decision 2026-12-02):
/// leaving by swipe, system back or the arrow asks first when something was
/// edited since the page opened or since the last successful save.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/scrutiny_form_helpers.dart';

const kUnsavedChangesTitle = 'Unsaved changes';
const kUnsavedChangesMessage =
    'Your changes are not saved. Leave this page without saving?';

/// Whether a page lies below the route of [context]. Unlike
/// `Navigator.canPop`, an open dialog or sheet on top doesn't count.
bool hasPageBelow(BuildContext context) =>
    ModalRoute.of(context)?.isFirst == false;

/// The user sees no save button: not the scrutineer, and the driver buttons
/// are hidden (submitted or approved form).
bool scrutinyNothingToSave({
  required bool isScrutineer,
  required bool? isSubmited,
  required bool locked,
}) =>
    !isScrutineer &&
    !showDriverScrutinyActions(isSubmited: isSubmited, locked: locked);

mixin UnsavedChangesMixin<T extends StatefulWidget> on State<T> {
  bool _unsaved = false;
  bool _asking = false;
  int _edits = 0;
  int _editsAtSaveStart = 0;

  /// Set in build: the user has no Save / Submit button (a Driver's submitted
  /// form), so there is nothing to warn about.
  bool nothingToSave = false;

  bool get hasUnsavedChanges => _unsaved && !nothingToSave;

  /// Back / swipe may pop without asking.
  bool get canLeaveFreely => !hasUnsavedChanges && hasPageBelow(context);

  /// The user edited something.
  void markEdited() {
    _edits++;
    if (!_unsaved) {
      safeSetState(() => _unsaved = true);
    }
  }

  /// `safeSetState` for a user edit.
  void editState(VoidCallback fn) => safeSetState(() {
        _edits++;
        _unsaved = true;
        fn();
      });

  /// When a save starts, before its data is read.
  void markSaveStarted() => _editsAtSaveStart = _edits;

  /// After a successful save. Edits made while it was running stay unsaved.
  void markSaved() {
    if (_unsaved && _edits == _editsAtSaveStart) {
      safeSetState(() => _unsaved = false);
    }
  }

  /// Leaves the page, asking first when there are unsaved changes.
  /// [ifNoPageBelow] runs when the page was opened by URL; without it
  /// `safePop` decides.
  Future<void> leavePage({VoidCallback? ifNoPageBelow}) async {
    if (_asking) {
      return;
    }
    if (hasUnsavedChanges) {
      _asking = true;
      final leave = await showScrutinyConfirmDialog(
        context,
        title: kUnsavedChangesTitle,
        message: kUnsavedChangesMessage,
        cancelText: 'Stay',
        confirmText: 'Leave',
      );
      _asking = false;
      if (!leave || !mounted) {
        return;
      }
    }
    if (ifNoPageBelow != null && !hasPageBelow(context)) {
      ifNoPageBelow();
    } else {
      context.safePop();
    }
  }
}

/// iOS turns its swipe-back off while a page blocks back. When [enabled], a
/// swipe from the left edge calls [onSwipe] instead (to ask first).
class UnsavedSwipeGuard extends StatefulWidget {
  const UnsavedSwipeGuard({
    super.key,
    required this.enabled,
    required this.onSwipe,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onSwipe;
  final Widget child;

  @override
  State<UnsavedSwipeGuard> createState() => _UnsavedSwipeGuardState();
}

class _UnsavedSwipeGuardState extends State<UnsavedSwipeGuard> {
  double _dragged = 0.0;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (widget.enabled &&
              Theme.of(context).platform == TargetPlatform.iOS)
            Positioned(
              left: 0.0,
              top: 0.0,
              bottom: 0.0,
              width: math.max(20.0, MediaQuery.paddingOf(context).left),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) => _dragged = 0.0,
                onHorizontalDragUpdate: (d) => _dragged += d.delta.dx,
                onHorizontalDragEnd: (d) {
                  if (_dragged > 60.0 || (d.primaryVelocity ?? 0.0) > 300.0) {
                    widget.onSwipe();
                  }
                },
              ),
            ),
        ],
      );
}
