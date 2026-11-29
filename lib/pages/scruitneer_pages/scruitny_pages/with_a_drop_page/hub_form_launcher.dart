import 'dart:async';

/// Opens a scrutiny form from the hub WITHOUT awaiting the push in the button
/// handler (SH2 / B2).
///
/// On web, browser BACK restores the previous stack through the router and
/// never completes the push future (go_router 12, URL reflects imperative
/// APIs). An awaited push would then keep the FFButtonWidget spinning forever
/// and the reload after it would never run. So the push is fire-and-forget:
/// the reload runs when the push future completes (back arrow / system back),
/// and the page's didUpdateWidget hook (called by the router on navigation,
/// incl. browser back) calls [end] and reloads as well.
///
/// [tryBegin] / [end] guard against opening two forms at once (double tap,
/// or a second card tapped while the first one's category is loading).
class HubFormLauncher {
  bool _busy = false;

  /// True between [tryBegin] and [end].
  bool get isBusy => _busy;

  /// Starts opening a form; false when one is already being opened.
  bool tryBegin() {
    if (_busy) {
      return false;
    }
    _busy = true;
    return true;
  }

  /// Allows opening a form again.
  void end() => _busy = false;

  /// Runs [push] without awaiting it here. When the pushed route returns
  /// (also on error), calls [end] and then [onReturn].
  void pushThen(
    Future<Object?> Function() push,
    void Function() onReturn,
  ) {
    unawaited(
      Future<Object?>.sync(push)
          .then<void>((_) {}, onError: (Object _) {})
          .whenComplete(() {
        end();
        onReturn();
      }),
    );
  }
}
