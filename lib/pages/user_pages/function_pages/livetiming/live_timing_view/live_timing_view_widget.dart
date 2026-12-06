import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/flutter_flow/flutter_flow_web_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'live_timing_view_model.dart';
export 'live_timing_view_model.dart';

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

  final scaffoldKey = GlobalKey<ScaffoldState>();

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

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      automaticallyImplyLeading: false,
      leading: InkWell(
        splashColor: Colors.transparent,
        focusColor: Colors.transparent,
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        onTap: () async {
          context.safePop();
        },
        child: Icon(
          Icons.arrow_back,
          color: FlutterFlowTheme.of(context).primaryText,
          size: 24.0,
        ),
      ),
      title: Text(
        'Live Timing',
        style: FlutterFlowTheme.of(context).headlineMedium.override(
              font: GoogleFonts.interTight(
                fontWeight: FontWeight.w500,
                fontStyle: FlutterFlowTheme.of(context)
                    .headlineMedium
                    .fontStyle,
              ),
              color: FlutterFlowTheme.of(context).primaryText,
              fontSize: 22.0,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w500,
              fontStyle:
                  FlutterFlowTheme.of(context).headlineMedium.fontStyle,
            ),
      ),
      actions: [],
      centerTitle: false,
      elevation: 15.0,
    );
  }

  Widget _statusScaffold(Widget child) => Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: _buildAppBar(),
        body: SafeArea(child: EventInfoMessageBody(child: child)),
      );

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
    if (_eventFuture == null) {
      return _statusScaffold(const EventInfoMissingState());
    }
    return FutureBuilder<List<EventsRow>>(
      future: _eventFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _statusScaffold(EventInfoErrorState(
            onRetry: () => safeSetState(() => _eventFuture = _loadEvent()),
          ));
        }
        // Customize what your widget looks like when it's loading.
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            body: Center(
              child: SizedBox(
                width: 40.0,
                height: 40.0,
                child: SpinKitWave(
                  color: FlutterFlowTheme.of(context).primary,
                  size: 40.0,
                ),
              ),
            ),
          );
        }
        List<EventsRow> liveTimingViewEventsRowList = snapshot.data!;

        final liveTimingViewEventsRow = liveTimingViewEventsRowList.isNotEmpty
            ? liveTimingViewEventsRowList.first
            : null;
        final liveTimingLink =
            liveTimingViewEventsRow?.eventLiveTimingLink?.trim() ?? '';

        return GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            appBar: _buildAppBar(),
            body: SafeArea(
              top: true,
              child: liveTimingLink.isEmpty
                  ? const EventInfoMessageBody(
                      child: AppEmptyState(
                        icon: Icons.timer_off_rounded,
                        title: kLiveTimingMissingTitle,
                        message: kLiveTimingMissingMessage,
                      ),
                    )
                  // The web view fills the space below the app bar. It used to be
                  // sized from the full screen height (plus padding and an empty
                  // box), which overflowed the page.
                  : Padding(
                      padding:
                          EdgeInsetsDirectional.fromSTEB(8.0, 10.0, 8.0, 10.0),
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
          ),
        );
      },
    );
  }
}
