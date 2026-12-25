import 'dart:async';

import '/backend/push/my_notifications.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/notifications_page/notifications_page_widget.dart';
import 'package:flutter/material.dart';

/// Badge text: '' = no badge, 10 and more = '9+'.
String unreadBadgeText(int unread) =>
    unread <= 0 ? '' : (unread > 9 ? '9+' : '$unread');

/// Race Day's bell with the unread count (N2, 2026-12-25); opens the
/// notifications list. Refreshes when shown and when the app comes back.
class NotificationsBell extends StatefulWidget {
  const NotificationsBell({super.key});

  @override
  State<NotificationsBell> createState() => _NotificationsBellState();
}

class _NotificationsBellState extends State<NotificationsBell> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
        onResume: () => unawaited(MyNotifications.refreshUnread()));
    unawaited(MyNotifications.refreshUnread());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return ValueListenableBuilder<int>(
      valueListenable: MyNotifications.unread,
      builder: (context, unread, _) {
        final text = unreadBadgeText(unread);
        return IconButton(
          tooltip:
              text.isEmpty ? 'Notifications' : 'Notifications, $text unread',
          constraints: const BoxConstraints(minWidth: 48.0, minHeight: 48.0),
          onPressed: () => context.pushNamed(NotificationsPageWidget.routeName),
          icon: Badge(
            isLabelVisible: text.isNotEmpty,
            backgroundColor: theme.error,
            textColor: theme.secondaryBackground,
            label: ExcludeSemantics(child: Text(text)),
            child: Icon(Icons.notifications_outlined,
                size: 24.0, color: theme.tertiary),
          ),
        );
      },
    );
  }
}
