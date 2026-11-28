import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Pull down to reload, in the theme colour. Also works with a mouse drag on
/// web/desktop. The [child] scroll view must use
/// `AlwaysScrollableScrollPhysics` so short or empty pages can be pulled.
class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: FlutterFlowTheme.of(context).primary,
        onRefresh: onRefresh,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: PointerDeviceKind.values.toSet(),
          ),
          child: child,
        ),
      );
}
