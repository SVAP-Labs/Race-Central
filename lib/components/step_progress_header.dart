import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';

/// "Step 2 of 6 · Racing number" with a thin gold progress bar, for
/// multi-page forms (entry forms). [step] is 0-based.
class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    super.key,
    required this.step,
    required this.titles,
    this.accentColor,
  });

  final int step;
  final List<String> titles;

  /// Bar colour; null = theme `primary`. Entry forms pass the event colour.
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final total = titles.length;
    final current = step.clamp(0, total - 1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(
                text: 'Step ${current + 1} of $total',
                style: theme.labelMedium.override(
                  color: theme.tertiary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.0,
                ),
              ),
              TextSpan(
                text: '  ·  ${titles[current]}',
                style: theme.labelMedium.override(
                  color: theme.primaryText,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.0,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (current + 1) / total),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6.0,
                color: accentColor ?? theme.primary,
                backgroundColor: theme.alternate,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
