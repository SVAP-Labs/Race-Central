import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// One tab of [AppNavBar]. [onSelect] opens the tab's page; each role decides
/// how (main tabs switch with `go`, Profile is pushed so its back arrow works).
class AppNavTab {
  const AppNavTab({
    required this.icon,
    required this.label,
    required this.onSelect,
  });

  final IconData icon;
  final String label;
  final void Function(BuildContext context) onSelect;
}

/// Bottom navigation bar shared by the Driver and Scrutineer bars. The tab
/// list (and so which pages open) stays with each role's bar widget.
///
/// Floating white bar; the open page's tab ([currentIndex]) gets a gold pill
/// behind a blue icon and a bold blue label. Tapping it does nothing, so pages
/// don't pile up in the history. Keeps clear of the phone's home indicator and
/// stays phone-width on wide web screens.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.tabs,
    required this.currentIndex,
  });

  final List<AppNavTab> tabs;

  /// Index of the open page's tab, or null when the page is not a tab.
  final int? currentIndex;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Align(
      alignment: AlignmentDirectional(0.0, 1.0),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12.0, 0.0, 12.0, 8.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560.0),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(24.0),
              border: Border.all(color: theme.alternate),
              boxShadow: [
                BoxShadow(
                  blurRadius: 20.0,
                  color: theme.tertiary.withValues(alpha: 0.14),
                  offset: const Offset(0.0, 6.0),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: _NavItem(
                      tab: tabs[i],
                      selected: i == currentIndex,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.tab, required this.selected});

  final AppNavTab tab;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final color = selected ? theme.tertiary : theme.secondaryText;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16.0),
        splashColor: theme.primary.withValues(alpha: 0.2),
        hoverColor: theme.primary.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        onTap: selected ? null : () => tab.onSelect(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: 60.0,
                height: 32.0,
                decoration: BoxDecoration(
                  color: selected ? theme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: Icon(tab.icon, color: color, size: 24.0),
              ),
              const SizedBox(height: 4.0),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.bodyMedium.override(
                  font: GoogleFonts.inter(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontStyle: theme.bodyMedium.fontStyle,
                  ),
                  color: color,
                  fontSize: 13.0,
                  letterSpacing: 0.0,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontStyle: theme.bodyMedium.fontStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
