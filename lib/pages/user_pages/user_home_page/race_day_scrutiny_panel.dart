import 'package:flutter/material.dart';

import '/backend/supabase/driver_entries.dart';
import '/components/scrutiny_status_badge.dart';
import '/flutter_flow/flutter_flow_theme.dart';

/// Race Day card: the driver's scrutiny status (Vehicle and Driver, same
/// OK / In Progress / Pending badges as the scrutineer's hub) and the
/// scrutineer's remarks when there are any (2026-12-20).
class RaceDayScrutinyPanel extends StatelessWidget {
  const RaceDayScrutinyPanel({super.key, required this.scrutiny});

  final RaceDayScrutiny scrutiny;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final labelStyle = theme.labelMedium.override(
      color: theme.secondaryText,
      letterSpacing: 0.0,
      fontWeight: FontWeight.w600,
    );
    final remarks = [
      if (scrutiny.vehicleRemarks.isNotEmpty)
        ('Vehicle remarks', scrutiny.vehicleRemarks),
      if (scrutiny.driverRemarks.isNotEmpty)
        ('Driver remarks', scrutiny.driverRemarks),
    ];

    Widget part(String label, HubScrutinyStatus status) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: labelStyle),
            const SizedBox(width: 8.0),
            ScrutinyStatusBadge(status: status),
          ],
        );

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(0.0, 4.0, 0.0, 8.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Scrutiny',
            style: theme.titleSmall.override(
              color: theme.primaryText,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8.0),
          Wrap(
            spacing: 16.0,
            runSpacing: 8.0,
            children: [
              part('Vehicle', scrutiny.vehicle),
              part('Driver', scrutiny.driver),
            ],
          ),
          for (final (label, text) in remarks)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$label: ', style: labelStyle),
                    TextSpan(
                      text: text,
                      style: theme.bodySmall.override(
                        color: theme.primaryText,
                        letterSpacing: 0.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
