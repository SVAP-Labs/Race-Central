import '/components/app_empty_state.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'package:flutter/material.dart';

/// Default texts for a failed load.
const String kAppErrorTitle = 'Could Not Load';
const String kAppErrorMessage =
    'Something went wrong while loading. Please check your connection and try again.';

/// Load-error card: the [AppEmptyState] look with a "Retry" button below.
/// Use instead of an endless spinner when a page's data fails to load.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.onRetry,
    this.title = kAppErrorTitle,
    this.message = kAppErrorMessage,
  });

  final VoidCallback onRetry;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppEmptyState(
          icon: Icons.cloud_off_rounded,
          title: title,
          message: message,
        ),
        FFButtonWidget(
          onPressed: onRetry,
          text: 'Retry',
          icon: const Icon(Icons.refresh_rounded, size: 20.0),
          options: FFButtonOptions(
            height: 48.0,
            padding: const EdgeInsetsDirectional.fromSTEB(24.0, 0.0, 24.0, 0.0),
            iconColor: theme.primaryText,
            color: theme.primary,
            textStyle: theme.titleSmall.override(
              color: theme.primaryText,
              letterSpacing: 0.0,
            ),
            elevation: 0.0,
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ],
    );
  }
}
