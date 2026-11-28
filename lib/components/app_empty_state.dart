import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';

/// Friendly "nothing here yet" card: brand-tinted icon badge, bold title and
/// a short explanation. Use for every empty list instead of bare text.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480.0),
          padding: const EdgeInsets.fromLTRB(24.0, 32.0, 24.0, 28.0),
          decoration: BoxDecoration(
            color: theme.secondaryBackground,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: theme.alternate),
            boxShadow: [
              BoxShadow(
                blurRadius: 16.0,
                color: theme.tertiary.withValues(alpha: 0.08),
                offset: const Offset(0.0, 6.0),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88.0,
                height: 88.0,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      theme.primary.withValues(alpha: 0.35),
                      theme.tertiary.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(icon, size: 44.0, color: theme.tertiary),
              ),
              const SizedBox(height: 20.0),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.titleLarge.override(
                  color: theme.primaryText,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.0,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.bodyMedium.override(
                  color: theme.secondaryText,
                  letterSpacing: 0.0,
                  lineHeight: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
