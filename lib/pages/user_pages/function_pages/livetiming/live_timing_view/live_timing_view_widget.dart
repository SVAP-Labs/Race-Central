import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_page.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/flutter_flow/flutter_flow_web_view.dart';
import 'package:flutter/material.dart';
import 'live_timing_view_model.dart';
export 'live_timing_view_model.dart';

/// Live Timing: the event's timing page in a web view that fills the screen
/// under the header. Built on the shared [AppPage] template.
class LiveTimingViewWidget extends StatefulWidget {
  const LiveTimingViewWidget({
    super.key,
    required this.eventID,
  });

  final String? eventID;

  static String routeName = 'liveTimingView';
  static String routePath = '/liveTimingView';

  @override
  State<LiveTimingViewWidget> createState() => _LiveTimingViewWidgetState();
}

class _LiveTimingViewWidgetState extends State<LiveTimingViewWidget> {
  late LiveTimingViewModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => LiveTimingViewModel());
    if (hasEventInfoId(widget.eventID)) {
      _eventFuture = _loadEvent();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Event row, loaded once (E7); replaced by Retry.
  Future<List<EventsRow>>? _eventFuture;

  Future<List<EventsRow>> _loadEvent() => EventsTable().queryRows(
        queryFn: (q) => q.eq(
          'event_uid',
          widget.eventID!,
        ),
        limit: 1,
      );

  static const String _title = 'Live Timing';

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
    if (_eventFuture == null) {
      return const AppPage.message(
        title: _title,
        message: EventInfoMissingState(),
      );
    }
    return FutureBuilder<List<EventsRow>>(
      future: _eventFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            message: EventInfoErrorState(
              onRetry: () => safeSetState(() => _eventFuture = _loadEvent()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const AppPage.loading(
            title: _title,
            skeleton: EventInfoLoading(),
          );
        }
        final rows = snapshot.data!;
        final event = rows.isNotEmpty ? rows.first : null;
        final liveTimingLink = event?.eventLiveTimingLink?.trim() ?? '';

        if (liveTimingLink.isEmpty) {
          return const AppPage.message(
            title: _title,
            message: AppEmptyState(
              icon: Icons.timer_off_rounded,
              title: kLiveTimingMissingTitle,
              message: kLiveTimingMissingMessage,
            ),
          );
        }

        final theme = FlutterFlowTheme.of(context);
        // The timing page fills the space under the header and scrolls on
        // its own. The card has no ClipRRect: clipping a platform view can
        // stop it drawing (see Live Streaming, 2026-12-23).
        return AppPage.fill(
          title: _title,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.secondaryBackground,
              borderRadius: BorderRadius.circular(22.0),
              border: Border.all(color: theme.alternate),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: LayoutBuilder(
                builder: (context, constraints) => FlutterFlowWebView(
                  content: liveTimingLink,
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  verticalScroll: true,
                  horizontalScroll: false,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
