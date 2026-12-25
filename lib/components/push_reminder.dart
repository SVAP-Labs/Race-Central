import 'dart:async';

import '/backend/push/push_notifications.dart';
import '/components/app_list_row.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';

/// Profile row "Notifications — On / Off" (2026-12-25), inside an
/// `AppListCard`. Off: asks for permission (or offers the phone
/// settings). On: opens the phone settings, the only place to turn it off.
class PushSettingsRow extends StatefulWidget {
  const PushSettingsRow({super.key});

  @override
  State<PushSettingsRow> createState() => _PushSettingsRowState();
}

class _PushSettingsRowState extends State<PushSettingsRow> {
  @override
  void initState() {
    super.initState();
    unawaited(PushNotifications.refresh());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PushPermission?>(
      valueListenable: PushNotifications.permission,
      builder: (context, permission, _) {
        final on = permission == PushPermission.on;
        return AppListRow(
          icon: on
              ? Icons.notifications_active_outlined
              : Icons.notifications_off_outlined,
          label: 'Notifications',
          value: switch (permission) {
            PushPermission.on => 'On',
            PushPermission.off => 'Off',
            null => '-',
          },
          valueColor: on ? FlutterFlowTheme.of(context).tertiary : null,
          onTap: () => unawaited(on
              ? PushNotifications.openPhoneSettings()
              : PushNotifications.turnOn(context)),
        );
      },
    );
  }
}

/// Notice Board card shown while notifications are off (2026-12-25).
class PushOffCard extends StatelessWidget {
  const PushOffCard({super.key, required this.onTurnOn, required this.onClose});

  final VoidCallback onTurnOn;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16.0, 4.0, 4.0, 4.0),
      decoration: BoxDecoration(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_off_outlined,
                  color: theme.tertiary, size: 24.0),
              const SizedBox(width: 12.0),
              Expanded(
                child: Text(
                  'Notifications are off',
                  style: theme.titleSmall
                      .override(color: theme.primaryText, letterSpacing: 0.0),
                ),
              ),
              IconButton(
                tooltip: 'Close',
                constraints:
                    const BoxConstraints(minWidth: 48.0, minHeight: 48.0),
                icon: Icon(Icons.close_rounded,
                    color: theme.secondaryText, size: 20.0),
                onPressed: onClose,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Text(
              'Turn them on to hear about new notices for the events you are '
              'approved for.',
              style: theme.bodyMedium.override(letterSpacing: 0.0),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48.0, 48.0)),
              onPressed: onTurnOn,
              child: Text(
                kPushTurnOnText,
                style: theme.titleSmall
                    .override(color: theme.tertiary, letterSpacing: 0.0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
