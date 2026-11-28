import '/components/app_message.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';

/// Rounded status pill (icon + text) tinted by [type]: success = green,
/// error = red, info = blue. With [onTap] it is tappable and shows a chevron;
/// without it, it is a plain label (no button look).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.type,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final AppMessageType type;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final accent = switch (type) {
      AppMessageType.error => theme.error,
      AppMessageType.success => theme.success,
      AppMessageType.info => theme.tertiary,
    };
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18.0, color: accent),
          const SizedBox(width: 6.0),
          Flexible(
            child: Text(
              label,
              style: theme.bodyMedium.override(
                color: theme.primaryText,
                fontWeight: FontWeight.w600,
                fontSize: 13.0,
                letterSpacing: 0.0,
              ),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4.0),
            Icon(Icons.chevron_right_rounded, size: 20.0, color: accent),
          ],
        ],
      ),
    );
    if (onTap == null) {
      return chip;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.0),
        onTap: onTap,
        child: chip,
      ),
    );
  }
}
