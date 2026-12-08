import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Lightweight loading placeholder: [rows] card-shaped rows (a round badge and
/// two text lines) with one soft gold shimmer sweep over the whole group. Use
/// instead of a spinner while a list is loading. The shimmer is a single
/// animation, runs only while the skeleton is on screen and is replaced by a
/// static placeholder when motion is reduced.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.rows = 6,
    this.padding = const EdgeInsets.all(16.0),
  });

  final int rows;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    Widget list = Padding(
      padding: padding,
      child: Column(
        children: [
          for (var i = 0; i < rows; i++) ...[
            if (i > 0) const SizedBox(height: 12.0),
            const AppSkeletonRow(),
          ],
        ],
      ),
    );
    if (!reduceMotion(context)) {
      list = list
          .animate(onPlay: (c) => c.repeat())
          .shimmer(
            duration: const Duration(milliseconds: 1400),
            color: theme.primary.withValues(alpha: 0.35),
          );
    }
    return Semantics(
      label: 'Loading',
      container: true,
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: list,
        ),
      ),
    );
  }
}

/// One skeleton card row (badge + two lines).
class AppSkeletonRow extends StatelessWidget {
  const AppSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final block = theme.alternate.withValues(alpha: 0.7);
    Widget bar(double? width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: block,
            borderRadius: BorderRadius.circular(6.0),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Row(
        children: [
          Container(
            width: 44.0,
            height: 44.0,
            decoration: BoxDecoration(color: block, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(double.infinity, 14.0),
                const SizedBox(height: 8.0),
                bar(120.0, 12.0),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
