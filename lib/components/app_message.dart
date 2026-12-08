import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';

/// Kind of short feedback message; picks the icon and accent colour.
enum AppMessageType { error, success, info }

/// Shows a short, styled feedback message (floating card with an icon and a
/// coloured accent) at the bottom of the screen. Use instead of a plain-text
/// SnackBar so messages look the same everywhere.
void showAppMessage(
  BuildContext context,
  String message, {
  AppMessageType type = AppMessageType.error,
  Duration duration = const Duration(seconds: 5),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    return;
  }
  final theme = FlutterFlowTheme.of(context);
  final accent = _accentColor(theme, type);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: duration,
      elevation: 6.0,
      backgroundColor: theme.secondaryBackground,
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
        side: BorderSide(color: accent.withValues(alpha: 0.4)),
      ),
      content: _AppMessageBody(message: message, type: type),
    ),
  );
}

Color _accentColor(FlutterFlowTheme theme, AppMessageType type) =>
    switch (type) {
      AppMessageType.error => theme.error,
      AppMessageType.success => theme.success,
      AppMessageType.info => theme.tertiary,
    };

IconData _icon(AppMessageType type) => switch (type) {
      AppMessageType.error => Icons.error_outline_rounded,
      AppMessageType.success => Icons.check_circle_outline_rounded,
      AppMessageType.info => Icons.info_outline_rounded,
    };

class _AppMessageBody extends StatelessWidget {
  const _AppMessageBody({required this.message, required this.type});

  final String message;
  final AppMessageType type;

  /// Success icon pops, error icon shakes (once); info stays still.
  Widget _animatedIcon(BuildContext context, Widget icon) => switch (type) {
        AppMessageType.success => icon.successPop(context),
        AppMessageType.error => icon.errorShake(context),
        AppMessageType.info => icon,
      };

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final accent = _accentColor(theme, type);
    return Container(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
      child: Row(
        children: [
          _animatedIcon(context, Icon(_icon(type), color: accent, size: 24.0)),
          const SizedBox(width: 12.0),
          Expanded(
            child: Text(
              message,
              style: theme.bodyMedium.override(
                color: theme.primaryText,
                letterSpacing: 0.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
