// Scrutiny status badge: OK (green), In Progress (brand blue), Pending
// (orange, the hub's original Pending colour). Shared by the scrutiny hub
// cards and the driver's Race Day card (2026-12-20) so both look the same.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '/flutter_flow/flutter_flow_theme.dart';
import '/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_helpers.dart';

export '/pages/scruitneer_pages/scruitny_pages/with_a_drop_page/scrutiny_hub_helpers.dart'
    show
        HubScrutinyStatus,
        kHubStatusOkLabel,
        kHubStatusInProgressLabel,
        kHubStatusPendingLabel;

/// Hub Pending colour, kept as it was before the badge became shared.
const _kPendingColor = Color(0xFFE67E22);

Color scrutinyStatusColor(BuildContext context, HubScrutinyStatus status) {
  final theme = FlutterFlowTheme.of(context);
  return switch (status) {
    HubScrutinyStatus.ok => theme.success,
    HubScrutinyStatus.inProgress => theme.tertiary,
    HubScrutinyStatus.pending => _kPendingColor,
  };
}

String scrutinyStatusLabel(HubScrutinyStatus status) => switch (status) {
      HubScrutinyStatus.ok => kHubStatusOkLabel,
      HubScrutinyStatus.inProgress => kHubStatusInProgressLabel,
      HubScrutinyStatus.pending => kHubStatusPendingLabel,
    };

/// Fixed-size badge (70 x 28); the text shrinks to fit at large zoom.
class ScrutinyStatusBadge extends StatelessWidget {
  const ScrutinyStatusBadge({super.key, required this.status});

  final HubScrutinyStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: 70.0,
      height: 28.0,
      decoration: BoxDecoration(
        color: scrutinyStatusColor(context, status),
        borderRadius: BorderRadius.circular(6.0),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Text(
            scrutinyStatusLabel(status),
            textAlign: TextAlign.center,
            style: theme.labelSmall.override(
              font: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontStyle: theme.labelSmall.fontStyle,
              ),
              color: Colors.white,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w600,
              fontStyle: theme.labelSmall.fontStyle,
            ),
          ),
        ),
      ),
    );
  }
}
