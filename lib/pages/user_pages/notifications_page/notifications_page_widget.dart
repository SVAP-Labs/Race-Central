import 'dart:async';

import '/backend/push/my_notifications.dart';
import '/backend/push/push_notifications.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/components/app_page.dart';
import '/components/app_skeleton.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const kNotificationsTitle = 'Notifications';
const kNotificationsEmptyTitle = 'No Notifications Yet';
const kNotificationsEmptyMessage =
    'New notices, entry approvals and scrutiny updates for your events appear '
    'here.';
const kNotificationsMarkAllText = 'Mark all as read';
const kNotificationsOlderText = 'Show older';

/// The driver's notifications of the last 90 days, newest first (N2,
/// 2026-12-25). Opened from the bell on Race Day. A tap marks the message as
/// read and opens the same page as the push.
class NotificationsPageWidget extends StatefulWidget {
  const NotificationsPageWidget({super.key});

  static String routeName = 'notificationsPage';
  static String routePath = '/notifications';

  @override
  State<NotificationsPageWidget> createState() =>
      _NotificationsPageWidgetState();
}

class _NotificationsPageWidgetState extends State<NotificationsPageWidget> {
  /// Null while loading for the first time.
  List<AppNotification>? _items;
  bool _failed = false;
  bool _hasOlder = false;
  bool _loadingOlder = false;

  /// A reload replaces the list, so an older page still loading is dropped.
  int _load = 0;

  @override
  void initState() {
    super.initState();
    MyNotifications.arrivals.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    MyNotifications.arrivals.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final load = ++_load;
    if (_failed) {
      setState(() => _failed = false);
    }
    try {
      final items = await MyNotifications.fetch();
      if (!mounted || load != _load) {
        return;
      }
      setState(() {
        _items = items;
        _hasOlder = items.length >= kNotificationsPageSize;
        _loadingOlder = false;
      });
    } catch (e) {
      debugPrint('Notifications: list failed: $e');
      if (mounted && load == _load) {
        // A list already on screen stays.
        setState(() {
          _failed = _items == null;
          _loadingOlder = false;
        });
      }
    }
  }

  Future<void> _loadOlder() async {
    final items = _items;
    if (items == null || items.isEmpty || _loadingOlder) {
      return;
    }
    final load = _load;
    setState(() => _loadingOlder = true);
    try {
      final older = await MyNotifications.fetch(before: items.last);
      if (!mounted || load != _load) {
        return;
      }
      setState(() {
        _items = [...?_items, ...older];
        _hasOlder = older.length >= kNotificationsPageSize;
        _loadingOlder = false;
      });
    } catch (e) {
      debugPrint('Notifications: older failed: $e');
      if (mounted && load == _load) {
        setState(() => _loadingOlder = false);
        showAppMessage(
            context, "Couldn't load older notifications. Please try again.");
      }
    }
  }

  void _markRead(Iterable<AppNotification> messages) {
    final ids = {
      for (final n in messages)
        if (!n.read) n.id,
    };
    if (ids.isEmpty) {
      return;
    }
    setState(() => _items = [
          for (final n in _items!) ids.contains(n.id) ? n.asRead() : n,
        ]);
    unawaited(MyNotifications.markRead(ids.toList()));
  }

  void _open(AppNotification n) {
    _markRead([n]);
    final route = pushRouteFromData(n.data);
    if (route != null) {
      openPushRoute(context, route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final items = _items;
    if (items == null) {
      return _failed
          ? AppPage.message(
              title: kNotificationsTitle,
              message: AppErrorState(onRetry: _reload),
            )
          : const AppPage.loading(
              title: kNotificationsTitle,
              skeleton: AppSkeletonList(),
            );
    }
    if (items.isEmpty) {
      return const AppPage.message(
        title: kNotificationsTitle,
        message: AppEmptyState(
          icon: Icons.notifications_none_rounded,
          title: kNotificationsEmptyTitle,
          message: kNotificationsEmptyMessage,
        ),
      );
    }
    final linkStyle =
        theme.titleSmall.override(color: theme.tertiary, letterSpacing: 0.0);
    return AppPage(
      title: kNotificationsTitle,
      children: [
        if (items.any((n) => !n.read))
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48.0, 48.0)),
              onPressed: () => _markRead(items),
              child: Text(kNotificationsMarkAllText, style: linkStyle),
            ),
          ),
        for (final n in items)
          NotificationTile(
            key: ValueKey(n.id),
            notification: n,
            onTap: () => _open(n),
          ),
        if (_hasOlder)
          Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48.0, 48.0)),
              onPressed: _loadingOlder ? null : _loadOlder,
              child: Text(
                _loadingOlder ? 'Loading…' : kNotificationsOlderText,
                style: linkStyle,
              ),
            ),
          ),
      ],
    );
  }
}

IconData notificationIcon(String type) => switch (type) {
      'N-01' => Icons.campaign_rounded,
      'N-02' => Icons.how_to_reg_rounded,
      'N-03' => Icons.verified_rounded,
      'N-04' => Icons.rate_review_rounded,
      _ => Icons.notifications_rounded,
    };

/// One message: icon badge, title, text, time. Unread = gold badge, bolder
/// title and a blue dot.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final n = notification;
    final title = n.title.trim().isEmpty ? '-' : n.title.trim();
    final sentAt = n.sentAt;
    final time = sentAt == null ? '-' : dateTimeFormat('d MMM, h:mm a', sentAt);
    final titleWeight = n.read ? FontWeight.w500 : FontWeight.w600;
    return Semantics(
      button: true,
      label: '${n.read ? '' : 'Unread. '}$title. ${n.body}. $time',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: theme.secondaryBackground,
        borderRadius: BorderRadius.circular(22.0),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.0),
              border: Border.all(color: theme.alternate),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48.0,
                  height: 48.0,
                  decoration: BoxDecoration(
                    color: n.read
                        ? theme.primaryBackground
                        : theme.primary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(notificationIcon(n.type),
                      color: theme.tertiary, size: 24.0),
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.titleSmall.override(
                          font: GoogleFonts.interTight(fontWeight: titleWeight),
                          color: theme.primaryText,
                          letterSpacing: 0.0,
                          fontWeight: titleWeight,
                        ),
                      ),
                      if (n.body.trim().isNotEmpty) ...[
                        const SizedBox(height: 4.0),
                        Text(
                          n.body.trim(),
                          style: theme.bodyMedium.override(
                            color: theme.primaryText,
                            letterSpacing: 0.0,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8.0),
                      Text(
                        time,
                        style: theme.bodySmall.override(
                          color: theme.secondaryText,
                          letterSpacing: 0.0,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!n.read)
                  Padding(
                    padding: const EdgeInsets.only(left: 12.0, top: 6.0),
                    child: Container(
                      width: 10.0,
                      height: 10.0,
                      decoration: BoxDecoration(
                        color: theme.tertiary,
                        shape: BoxShape.circle,
                      ),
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
