import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// White card holding [AppListRow]s with a hairline between them (radius 22,
/// `alternate` border, like `AppCard`). First used on Profile (2026-12-26).
class AppListCard extends StatelessWidget {
  const AppListCard({super.key, required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Material(
      color: theme.secondaryBackground,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22.0),
        side: BorderSide(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1.0,
                thickness: 1.0,
                indent: 56.0,
                color: theme.alternate,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// One tappable line of an [AppListCard]: icon, label, optional value, chevron
/// (56 dp).
class AppListRow extends StatelessWidget {
  const AppListRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? value;

  /// Defaults to `secondaryText`.
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    TextStyle style(Color color) => theme.bodyLarge.override(
          font: GoogleFonts.inter(fontWeight: FontWeight.w500),
          color: color,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w500,
        );
    return Semantics(
      button: true,
      label: value == null ? label : '$label, $value',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56.0),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 12.0, 12.0, 12.0),
            child: Row(
              children: [
                Icon(icon, color: theme.tertiary, size: 24.0),
                const SizedBox(width: 16.0),
                Expanded(child: Text(label, style: style(theme.primaryText))),
                if (value != null) ...[
                  const SizedBox(width: 8.0),
                  Text(value!, style: style(valueColor ?? theme.secondaryText)),
                ],
                const SizedBox(width: 4.0),
                Icon(Icons.chevron_right_rounded,
                    color: theme.secondaryText, size: 24.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
