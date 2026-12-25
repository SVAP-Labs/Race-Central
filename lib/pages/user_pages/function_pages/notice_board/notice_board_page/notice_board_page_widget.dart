import 'dart:async';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/push/push_notifications.dart';
import '/backend/schema/enums/enums.dart';
import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_page.dart';
import '/components/push_reminder.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/pages/user_pages/function_pages/as_a_pdf/as_a_pdf_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'notice_board_page_model.dart';
export 'notice_board_page_model.dart';

/// Notice Board: the event's notices as tappable cards (each opens in the PDF
/// sheet). Built on the shared [AppPage] template; the event name is the
/// header subtitle.
class NoticeBoardPageWidget extends StatefulWidget {
  const NoticeBoardPageWidget({
    super.key,
    required this.eventId,
    required this.eventName,
  });

  final String? eventId;
  final String? eventName;

  static String routeName = 'noticeBoardPage';
  static String routePath = '/NoticeBoard';

  @override
  State<NoticeBoardPageWidget> createState() => _NoticeBoardPageWidgetState();
}

class _NoticeBoardPageWidgetState extends State<NoticeBoardPageWidget> {
  late NoticeBoardPageModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => NoticeBoardPageModel());
    if (hasEventInfoId(widget.eventId)) {
      _noticesFuture = _loadNotices();
    }
    PushNotifications.permission.addListener(_onPushPermission);
    unawaited(_checkPushCard());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    PushNotifications.permission.removeListener(_onPushPermission);
    _model.dispose();

    super.dispose();
  }

  /// "Notifications are off" card: drivers only, hidden for 14 days once closed.
  bool _pushCardDue = false;

  bool get _showPushCard =>
      _pushCardDue && PushNotifications.permission.value == PushPermission.off;

  void _onPushPermission() => safeSetState(() {});

  Future<void> _checkPushCard() async {
    if (currentUserDocument?.role != UserRole.Driver) {
      return;
    }
    final due = await PushNotifications.noticeCardDue();
    if (!due || !mounted) {
      return;
    }
    safeSetState(() => _pushCardDue = true);
    await PushNotifications.refresh();
  }

  void _closePushCard() {
    safeSetState(() => _pushCardDue = false);
    unawaited(PushNotifications.closeNoticeCard());
  }

  /// Event notices, loaded once (E7); replaced by Retry.
  Future<List<EventNoticeboardRow>>? _noticesFuture;

  Future<List<EventNoticeboardRow>> _loadNotices() =>
      EventNoticeboardTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventId!,
            )
            .order('notice_order'),
      );

  static const String _title = 'Notice Board';

  String get _eventName => valueOrDash(widget.eventName);

  Future<void> _openNotice(EventNoticeboardRow item) async {
    await showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      context: context,
      builder: (context) {
        return WebViewAware(
          child: GestureDetector(
            onTap: () {
              FocusScope.of(context).unfocus();
              FocusManager.instance.primaryFocus?.unfocus();
            },
            child: Padding(
              padding: MediaQuery.viewInsetsOf(context),
              child: Container(
                height: MediaQuery.sizeOf(context).height * 0.85,
                child: AsAPdfWidget(
                  fileName: item.noticeTitle,
                  fileUrl: item.fileUrl,
                ),
              ),
            ),
          ),
        );
      },
    ).then((value) => safeSetState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
    if (_noticesFuture == null) {
      return AppPage.message(
        title: _title,
        subtitle: _eventName,
        message: const EventInfoMissingState(),
      );
    }
    return FutureBuilder<List<EventNoticeboardRow>>(
      future: _noticesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            subtitle: _eventName,
            message: EventInfoErrorState(
              onRetry: () =>
                  safeSetState(() => _noticesFuture = _loadNotices()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return AppPage.loading(
            title: _title,
            subtitle: _eventName,
            skeleton: const EventInfoLoading(),
          );
        }
        final notices = snapshot.data!;
        return AppPage(
          title: _title,
          subtitle: _eventName,
          children: [
            if (_showPushCard)
              PushOffCard(
                onTurnOn: () => PushNotifications.turnOn(context),
                onClose: _closePushCard,
              ),
            if (notices.isEmpty)
              const AppEmptyState(
                icon: Icons.sticky_note_2_outlined,
                title: kNoticesEmptyTitle,
                message: kNoticesEmptyMessage,
              )
            else
              for (var i = 0; i < notices.length; i++)
                _NoticeTile(
                  key: Key('Key7w8_${i}_of_${notices.length}'),
                  title: notices[i].noticeTitle,
                  published:
                      dateTimeFormat("dd-MM-y h:mm a", notices[i].publishedAt),
                  description: notices[i].noticeDescription,
                  onTap: () => _openNotice(notices[i]),
                ),
          ],
        );
      },
    );
  }
}

/// One notice: icon badge, title, published date, description, chevron
/// (48 dp+ target).
class _NoticeTile extends StatelessWidget {
  const _NoticeTile({
    super.key,
    required this.title,
    required this.published,
    required this.description,
    required this.onTap,
  });

  final String? title;
  final String? published;
  final String? description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final name = valueOrDash(title);
    final date = valueOrDash(published);
    final text = valueOrDash(description);
    return Semantics(
      button: true,
      label: 'Open notice $name, published $date. $text',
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
                    color: theme.primary.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.campaign_rounded,
                      color: theme.tertiary, size: 24.0),
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.titleSmall.override(
                          font: GoogleFonts.interTight(
                              fontWeight: FontWeight.w600),
                          color: theme.primaryText,
                          letterSpacing: 0.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1.0),
                            child: Icon(Icons.schedule_rounded,
                                size: 16.0, color: theme.secondaryText),
                          ),
                          const SizedBox(width: 4.0),
                          Expanded(
                            child: Text(
                              date,
                              style: theme.bodySmall.override(
                                font: GoogleFonts.inter(
                                    fontWeight: FontWeight.w500),
                                color: theme.secondaryText,
                                letterSpacing: 0.0,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        text,
                        style: theme.bodyMedium.override(
                          font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                          color: theme.primaryText,
                          letterSpacing: 0.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8.0),
                Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: Icon(Icons.chevron_right_rounded,
                      color: theme.secondaryText, size: 24.0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
