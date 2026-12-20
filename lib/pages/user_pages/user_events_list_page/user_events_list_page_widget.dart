import 'dart:async';

import '/backend/push/push_notifications.dart';
import '/backend/schema/enums/enums.dart';
import '/components/app_empty_state.dart';
import '/components/status_chip.dart';
import '/backend/supabase/driver_entries.dart';
import '/backend/review_demo.dart';
import '/components/app_message.dart';
import '/components/pull_to_refresh.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/pages/components/driver_nav_bar/driver_nav_bar_widget.dart';
import '/pages/user_pages/event_details/event_details_widget.dart';
import '/pages/user_pages/iame_pages/iame_event_registration/iame_event_registration_widget.dart';
import '/pages/user_pages/jk_pages/j_k_registration_component/j_k_registration_component_widget.dart';
import '/pages/user_pages/meco_pages/event_registration_component/event_registration_component_widget.dart';
import '/index.dart';
import '/pages/user_pages/event_registration_guard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'user_events_list_page_model.dart';
export 'user_events_list_page_model.dart';

/// Create a Page which shows List of Events.
///
/// Each Event shall look llike a card
class UserEventsListPageWidget extends StatefulWidget {
  const UserEventsListPageWidget({super.key});

  static String routeName = 'userEventsListPage';
  static String routePath = '/user-events-list';

  @override
  State<UserEventsListPageWidget> createState() =>
      _UserEventsListPageWidgetState();
}

class _UserEventsListPageWidgetState extends State<UserEventsListPageWidget>
    with TickerProviderStateMixin {
  late UserEventsListPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  /// Demo organiser id for a tester account (null for everyone else); read
  /// once per stream, re-read on pull-to-refresh.
  Future<String?>? _demoOrganiserId;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => UserEventsListPageModel());

    _model.tabBarController = TabController(
      vsync: this,
      length: 2,
      initialIndex: 0,
    )..addListener(() => safeSetState(() {}));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      safeSetState(() {});
      if (currentUserDocument?.role == UserRole.Driver && mounted) {
        // N1: notification permission + device token (once per app start).
        unawaited(PushNotifications.setUpForDriver(context));
      }
    });
  }

  @override
  void didUpdateWidget(covariant UserEventsListPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Shown again (e.g. go back from a form reuses this State): reload the
    // entries so a just-submitted registration shows its new status.
    _model.entries.invalidate();
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Pull-to-refresh (both tabs): re-subscribes the events list and reloads
  /// the driver's registrations; keeps the lists if reloading fails.
  Future<void> _refreshPage() async {
    try {
      await _model.entries.refresh();
      if (mounted) {
        safeSetState(() {
          _demoOrganiserId = null;
          _model.userEventsListPageSupabaseStream = null;
        });
      }
    } on Exception {
      if (mounted) {
        showAppMessage(context, "Couldn't refresh. Check your connection.");
      }
    }
  }

  /// Shown when an event has no (or a broken) cover image.
  Widget _coverPlaceholder(BuildContext context, Object _, StackTrace? __) =>
      Container(
        height: 200.0,
        color: FlutterFlowTheme.of(context).alternate,
        child: Icon(
          Icons.image_outlined,
          color: FlutterFlowTheme.of(context).secondaryText,
          size: 40.0,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EventsRow>>(
      stream: _model.userEventsListPageSupabaseStream ??= SupaFlow.client
          .from("events")
          .stream(primaryKey: ['event_uid'])
          .eqOrNull(
            'is_public',
            true,
          )
          .order('eventStartDate', ascending: true)
          .map((list) => list.map((item) => EventsRow(item)).toList())
          // Tester accounts also see the demo organiser's non-public events
          // (App Review / testing, task RL3). Unchanged for everyone else.
          .asyncMap((events) async {
            final demoId = await (_demoOrganiserId ??=
                reviewDemoOrganiserId(currentUserUid));
            if (demoId == null) {
              return events;
            }
            return mergeDemoEvents(
              events,
              await reviewDemoEvents(currentUserUid, demoOrganiserId: demoId),
              demoOrganiserId: demoId,
            );
          }),
      builder: (context, snapshot) {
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
        List<EventsRow> userEventsListPageEventsRowList = snapshot.data!;

        return GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(120.0),
              child: AppBar(
                backgroundColor: FlutterFlowTheme.of(context).primary,
                automaticallyImplyLeading: false,
                actions: [],
                flexibleSpace: FlexibleSpaceBar(
                  background: ClipRRect(
                    borderRadius: BorderRadius.circular(8.0),
                    child: Image.asset(
                      'assets/images/Banner_Image.png',
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
                centerTitle: false,
                toolbarHeight: 80.0,
                elevation: 5.0,
              ),
            ),
            body: SafeArea(
              top: true,
              child: Stack(
                children: [
                  Column(
                    children: [
                      Align(
                        alignment: Alignment(0.0, 0),
                        child: TabBar(
                          labelColor: FlutterFlowTheme.of(context).primaryText,
                          unselectedLabelColor:
                              FlutterFlowTheme.of(context).accent2,
                          labelStyle:
                              FlutterFlowTheme.of(context).titleMedium.override(
                                    font: GoogleFonts.interTight(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontStyle,
                                  ),
                          unselectedLabelStyle:
                              FlutterFlowTheme.of(context).titleMedium.override(
                                    font: GoogleFonts.interTight(
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontStyle,
                                  ),
                          indicatorColor: FlutterFlowTheme.of(context).primary,
                          indicatorWeight: 5.0,
                          tabs: [
                            Tab(
                              text: 'Upcoming Events',
                            ),
                            Tab(
                              text: 'Registered Events',
                            ),
                          ],
                          controller: _model.tabBarController,
                          onTap: (i) async {
                            [() async {}, () async {}][i]();
                          },
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          controller: _model.tabBarController,
                          children: [
                            PullToRefresh(
                              onRefresh: _refreshPage,
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Padding(
                                      padding: EdgeInsetsDirectional.fromSTEB(
                                          16.0, 0.0, 16.0, 0.0),
                                      child: Builder(
                                        builder: (context) {
                                          final upComingEvents =
                                              userEventsListPageEventsRowList
                                                  .toList();
                                          if (upComingEvents.isEmpty) {
                                            return AppEmptyState(
                                              icon:
                                                  Icons.event_available_rounded,
                                              title: 'No events open right now',
                                              message:
                                                  'New events will appear here as soon as organisers publish them. Pull down to refresh.',
                                            );
                                          }

                                          return ListView.separated(
                                            padding: EdgeInsets.fromLTRB(
                                              0,
                                              16.0,
                                              0,
                                              16.0,
                                            ),
                                            primary: false,
                                            shrinkWrap: true,
                                            scrollDirection: Axis.vertical,
                                            itemCount: upComingEvents.length,
                                            separatorBuilder: (_, __) =>
                                                SizedBox(height: 16.0),
                                            itemBuilder:
                                                (context, upComingEventsIndex) {
                                              final upComingEventsItem =
                                                  upComingEvents[
                                                      upComingEventsIndex];
                                              return Card(
                                                clipBehavior:
                                                    Clip.antiAliasWithSaveLayer,
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryBackground,
                                                elevation: 2.0,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12.0),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12.0),
                                                      child: Image.network(
                                                        getCORSProxyUrl(
                                                          upComingEventsItem
                                                                  .eventCoverImage ??
                                                              '',
                                                        ),
                                                        errorBuilder:
                                                            _coverPlaceholder,
                                                        width:
                                                            MediaQuery.sizeOf(
                                                                        context)
                                                                    .width *
                                                                1.0,
                                                        height: 200.0,
                                                        fit: BoxFit.fill,
                                                      ),
                                                    ),
                                                    Padding(
                                                      padding:
                                                          EdgeInsets.all(16.0),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            upComingEventsItem
                                                                    .eventName ??
                                                                '',
                                                            style: FlutterFlowTheme
                                                                    .of(context)
                                                                .titleLarge
                                                                .override(
                                                                  font: GoogleFonts
                                                                      .interTight(
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    fontStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .titleLarge
                                                                        .fontStyle,
                                                                  ),
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .titleLarge
                                                                      .fontStyle,
                                                                ),
                                                          ),
                                                          Padding(
                                                            padding:
                                                                EdgeInsetsDirectional
                                                                    .fromSTEB(
                                                                        0.0,
                                                                        8.0,
                                                                        0.0,
                                                                        0.0),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              children: [
                                                                Icon(
                                                                  Icons
                                                                      .calendar_today,
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .accent2,
                                                                  size: 16.0,
                                                                ),
                                                                Text(
                                                                  '${dateTimeFormat("yMMMd", upComingEventsItem.eventStartDate)} - ${dateTimeFormat("yMMMd", upComingEventsItem.eventEndDate)}',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .inter(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .secondaryText,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                              ].divide(SizedBox(
                                                                  width: 8.0)),
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding:
                                                                EdgeInsetsDirectional
                                                                    .fromSTEB(
                                                                        0.0,
                                                                        4.0,
                                                                        0.0,
                                                                        0.0),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              children: [
                                                                Icon(
                                                                  Icons
                                                                      .location_on,
                                                                  color: FlutterFlowTheme.of(
                                                                          context)
                                                                      .accent2,
                                                                  size: 16.0,
                                                                ),
                                                                Text(
                                                                  valueOrDefault<
                                                                      String>(
                                                                    upComingEventsItem
                                                                        .raceEventLocation,
                                                                    'NA',
                                                                  ),
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .inter(
                                                                          fontWeight: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontWeight,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .secondaryText,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontWeight,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                              ].divide(SizedBox(
                                                                  width: 8.0)),
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding:
                                                                EdgeInsetsDirectional
                                                                    .fromSTEB(
                                                                        0.0,
                                                                        10.0,
                                                                        0.0,
                                                                        0.0),
                                                            child: Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .max,
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                FFButtonWidget(
                                                                  onPressed:
                                                                      () async {
                                                                    if (!eventReadyForRegistration(upComingEventsItem)) {
                                                                      showAppMessage(context, kEventNotReadyMessage,
                                                                          type: AppMessageType.info);
                                                                      return;
                                                                    }
                                                                    await showModalBottomSheet(
                                                                      isScrollControlled:
                                                                          true,
                                                                      backgroundColor:
                                                                          Colors
                                                                              .transparent,
                                                                      enableDrag:
                                                                          false,
                                                                      context:
                                                                          context,
                                                                      builder:
                                                                          (context) {
                                                                        return WebViewAware(
                                                                          child:
                                                                              GestureDetector(
                                                                            onTap:
                                                                                () {
                                                                              FocusScope.of(context).unfocus();
                                                                              FocusManager.instance.primaryFocus?.unfocus();
                                                                            },
                                                                            child:
                                                                                Padding(
                                                                              padding: MediaQuery.viewInsetsOf(context),
                                                                              child: Container(
                                                                                height: MediaQuery.sizeOf(context).height * 0.65,
                                                                                child: EventDetailsWidget(
                                                                                  pEventUD: upComingEventsItem.eventUid,
                                                                                  pChmpshipID: upComingEventsItem.eventChampionship,
                                                                                  eventpColour: upComingEventsItem.eventPColour,
                                                                                  eventpText: upComingEventsItem.eventPText,
                                                                                ),
                                                                              ),
                                                                            ),
                                                                          ),
                                                                        );
                                                                      },
                                                                    ).then((value) =>
                                                                        safeSetState(
                                                                            () {}));
                                                                  },
                                                                  text:
                                                                      'View Event Details',
                                                                  options:
                                                                      FFButtonOptions(
                                                                    height:
                                                                        28.0,
                                                                    padding: EdgeInsetsDirectional
                                                                        .fromSTEB(
                                                                            16.0,
                                                                            0.0,
                                                                            16.0,
                                                                            0.0),
                                                                    iconPadding:
                                                                        EdgeInsetsDirectional.fromSTEB(
                                                                            0.0,
                                                                            0.0,
                                                                            0.0,
                                                                            0.0),
                                                                    color: FlutterFlowTheme.of(
                                                                            context)
                                                                        .primaryBackground,
                                                                    textStyle: FlutterFlowTheme.of(
                                                                            context)
                                                                        .titleSmall
                                                                        .override(
                                                                          font:
                                                                              GoogleFonts.interTight(
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                          ),
                                                                          color:
                                                                              FlutterFlowTheme.of(context).primaryText,
                                                                          fontSize:
                                                                              12.0,
                                                                          letterSpacing:
                                                                              0.0,
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .titleSmall
                                                                              .fontStyle,
                                                                        ),
                                                                    elevation:
                                                                        10.0,
                                                                    borderSide:
                                                                        BorderSide(
                                                                      color: FlutterFlowTheme.of(
                                                                              context)
                                                                          .alternate,
                                                                      width:
                                                                          2.0,
                                                                    ),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            8.0),
                                                                    hoverColor:
                                                                        FlutterFlowTheme.of(context)
                                                                            .success,
                                                                  ),
                                                                ),
                                                                if (registrationOpen(
                                                                    upComingEventsItem
                                                                        .eventRegEndDate))
                                                                  FFButtonWidget(
                                                                    onPressed:
                                                                        () async {
                                                                      if (!eventReadyForRegistration(upComingEventsItem)) {
                                                                        showAppMessage(context, kEventNotReadyMessage,
                                                                            type: AppMessageType.info);
                                                                        return;
                                                                      }
                                                                      FFAppState()
                                                                              .userChoosenEvent =
                                                                          upComingEventsItem
                                                                              .eventUid ?? '';
                                                                      safeSetState(
                                                                          () {});
                                                                      if (upComingEventsItem
                                                                              .eventType ==
                                                                          'Karting_IAME') {
                                                                        await showModalBottomSheet(
                                                                          isScrollControlled:
                                                                              true,
                                                                          backgroundColor:
                                                                              Colors.transparent,
                                                                          enableDrag:
                                                                              false,
                                                                          context:
                                                                              context,
                                                                          builder:
                                                                              (context) {
                                                                            return WebViewAware(
                                                                              child: GestureDetector(
                                                                                onTap: () {
                                                                                  FocusScope.of(context).unfocus();
                                                                                  FocusManager.instance.primaryFocus?.unfocus();
                                                                                },
                                                                                child: Padding(
                                                                                  padding: MediaQuery.viewInsetsOf(context),
                                                                                  child: IameEventRegistrationWidget(
                                                                                    pEventUD: upComingEventsItem.eventUid,
                                                                                    pChmpshipID: upComingEventsItem.eventChampionship,
                                                                                    pBanner: upComingEventsItem.eventBanner,
                                                                                    pLateFeeDate: upComingEventsItem.evenLateFeeDate,
                                                                                    eventpColour: upComingEventsItem.eventPColour,
                                                                                    eventpText: upComingEventsItem.eventPText,
                                                                                    eventPayQR: upComingEventsItem.paymentQR,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            );
                                                                          },
                                                                        ).then((value) =>
                                                                            safeSetState(() {}));
                                                                      } else if (upComingEventsItem
                                                                              .eventType ==
                                                                          'Karting') {
                                                                        await showModalBottomSheet(
                                                                          isScrollControlled:
                                                                              true,
                                                                          backgroundColor:
                                                                              Colors.transparent,
                                                                          enableDrag:
                                                                              false,
                                                                          context:
                                                                              context,
                                                                          builder:
                                                                              (context) {
                                                                            return WebViewAware(
                                                                              child: GestureDetector(
                                                                                onTap: () {
                                                                                  FocusScope.of(context).unfocus();
                                                                                  FocusManager.instance.primaryFocus?.unfocus();
                                                                                },
                                                                                child: Padding(
                                                                                  padding: MediaQuery.viewInsetsOf(context),
                                                                                  child: EventRegistrationComponentWidget(
                                                                                    pEventUD: upComingEventsItem.eventUid,
                                                                                    pChmpshipID: upComingEventsItem.eventChampionship,
                                                                                    pBanner: upComingEventsItem.eventBanner,
                                                                                    pLateFeeDate: upComingEventsItem.evenLateFeeDate,
                                                                                    eventpColour: upComingEventsItem.eventPColour,
                                                                                    eventpText: upComingEventsItem.eventPText,
                                                                                    eventNote: valueOrDefault<String>(
                                                                                      upComingEventsItem.eventNotes,
                                                                                      '-',
                                                                                    ),
                                                                                    enableNote: upComingEventsItem.noteEnable,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            );
                                                                          },
                                                                        ).then((value) =>
                                                                            safeSetState(() {}));
                                                                      } else if (upComingEventsItem
                                                                              .eventType ==
                                                                          'Racing') {
                                                                        await showModalBottomSheet(
                                                                          isScrollControlled:
                                                                              true,
                                                                          backgroundColor:
                                                                              Colors.transparent,
                                                                          enableDrag:
                                                                              false,
                                                                          context:
                                                                              context,
                                                                          builder:
                                                                              (context) {
                                                                            return WebViewAware(
                                                                              child: GestureDetector(
                                                                                onTap: () {
                                                                                  FocusScope.of(context).unfocus();
                                                                                  FocusManager.instance.primaryFocus?.unfocus();
                                                                                },
                                                                                child: Padding(
                                                                                  padding: MediaQuery.viewInsetsOf(context),
                                                                                  child: JKRegistrationComponentWidget(
                                                                                    pEventUD: upComingEventsItem.eventUid,
                                                                                    pChmpshipID: upComingEventsItem.eventChampionship,
                                                                                    pBanner: upComingEventsItem.eventBanner,
                                                                                    pLateFeeDate: upComingEventsItem.evenLateFeeDate,
                                                                                    eventpColour: upComingEventsItem.eventPColour,
                                                                                    eventpText: upComingEventsItem.eventPText,
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                            );
                                                                          },
                                                                        ).then((value) =>
                                                                            safeSetState(() {}));
                                                                      }
                                                                    },
                                                                    text:
                                                                        'Register for Event',
                                                                    options:
                                                                        FFButtonOptions(
                                                                      height:
                                                                          28.0,
                                                                      padding: EdgeInsetsDirectional.fromSTEB(
                                                                          16.0,
                                                                          0.0,
                                                                          16.0,
                                                                          0.0),
                                                                      iconPadding: EdgeInsetsDirectional.fromSTEB(
                                                                          0.0,
                                                                          0.0,
                                                                          0.0,
                                                                          0.0),
                                                                      color: FlutterFlowTheme.of(
                                                                              context)
                                                                          .primaryBackground,
                                                                      textStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .titleSmall
                                                                          .override(
                                                                            font:
                                                                                GoogleFonts.interTight(
                                                                              fontWeight: FontWeight.w600,
                                                                              fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                            ),
                                                                            color:
                                                                                FlutterFlowTheme.of(context).primaryText,
                                                                            fontSize:
                                                                                12.0,
                                                                            letterSpacing:
                                                                                0.0,
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                          ),
                                                                      elevation:
                                                                          10.0,
                                                                      borderSide:
                                                                          BorderSide(
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .alternate,
                                                                        width:
                                                                            2.0,
                                                                      ),
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              8.0),
                                                                      hoverColor:
                                                                          FlutterFlowTheme.of(context)
                                                                              .success,
                                                                    ),
                                                                  )
                                                                else
                                                                  // Registration over: say so instead of
                                                                  // leaving an empty space (user 2026-12-21).
                                                                  const Flexible(
                                                                    child:
                                                                        StatusChip(
                                                                      type: AppMessageType
                                                                          .error,
                                                                      icon: Icons
                                                                          .event_busy_rounded,
                                                                      label:
                                                                          kUpcomingRegistrationClosedLabel,
                                                                    ),
                                                                  ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ),
                                    Container(
                                      width: double.infinity,
                                      height: 100.0,
                                      decoration: BoxDecoration(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            PullToRefresh(
                              onRefresh: _refreshPage,
                              child: SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Padding(
                                      padding: EdgeInsetsDirectional.fromSTEB(
                                          16.0, 0.0, 16.0, 0.0),
                                      child: AuthUserStreamWidget(
                                        builder: (context) =>
                                            FutureBuilder<List<DriverEntry>>(
                                          future: _model.entries.forDriver(
                                              valueOrDefault(
                                                  currentUserDocument
                                                      ?.supaBaseUID,
                                                  '')),
                                          builder: (context, snapshot) {
                                            // Customize what your widget looks like when it's loading.
                                            if (!snapshot.hasData) {
                                              return Center(
                                                child: SizedBox(
                                                  width: 40.0,
                                                  height: 40.0,
                                                  child: SpinKitWave(
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .primary,
                                                    size: 40.0,
                                                  ),
                                                ),
                                              );
                                            }
                                            List<DriverEntry>
                                                listViewEventRegistrationsRowList =
                                                snapshot.data!;

                                            if (listViewEventRegistrationsRowList
                                                .isEmpty) {
                                              return AppEmptyState(
                                                icon: Icons.how_to_reg_rounded,
                                                title:
                                                    "You haven't registered yet",
                                                message:
                                                    'Find an event in Upcoming Events and tap Register.',
                                              );
                                            }

                                            return ListView.separated(
                                              padding: EdgeInsets.fromLTRB(
                                                0,
                                                16.0,
                                                0,
                                                16.0,
                                              ),
                                              primary: false,
                                              shrinkWrap: true,
                                              scrollDirection: Axis.vertical,
                                              itemCount:
                                                  listViewEventRegistrationsRowList
                                                      .length,
                                              separatorBuilder: (_, __) =>
                                                  SizedBox(height: 16.0),
                                              itemBuilder:
                                                  (context, listViewIndex) {
                                                final listViewEventRegistrationsRow =
                                                    listViewEventRegistrationsRowList[
                                                            listViewIndex]
                                                        .registration;
                                                return Builder(
                                                  builder: (context) {
                                                    final cardEventsRow =
                                                        listViewEventRegistrationsRowList[
                                                                listViewIndex]
                                                            .event;
                                                    // Guard: event row missing -> no card.
                                                    if (cardEventsRow == null) {
                                                      return SizedBox.shrink();
                                                    }

                                                    return Card(
                                                      clipBehavior: Clip
                                                          .antiAliasWithSaveLayer,
                                                      color: FlutterFlowTheme
                                                              .of(context)
                                                          .secondaryBackground,
                                                      elevation: 2.0,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(12.0),
                                                      ),
                                                      child: Column(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          ClipRRect(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        12.0),
                                                            child:
                                                                Image.network(
                                                              getCORSProxyUrl(
                                                                cardEventsRow
                                                                        .eventCoverImage ??
                                                                    '',
                                                              ),
                                                              errorBuilder:
                                                                  _coverPlaceholder,
                                                              width: MediaQuery
                                                                          .sizeOf(
                                                                              context)
                                                                      .width *
                                                                  1.0,
                                                              height: 200.0,
                                                              fit: BoxFit.fill,
                                                            ),
                                                          ),
                                                          Padding(
                                                            padding:
                                                                EdgeInsets.all(
                                                                    16.0),
                                                            child: Column(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .max,
                                                                  mainAxisAlignment:
                                                                      MainAxisAlignment
                                                                          .spaceBetween,
                                                                  children: [
                                                                    Expanded(
                                                                      child:
                                                                          Container(
                                                                        width: MediaQuery.sizeOf(context).width *
                                                                            0.7,
                                                                        decoration:
                                                                            BoxDecoration(),
                                                                        child:
                                                                            Text(
                                                                          valueOrDefault<
                                                                              String>(
                                                                            cardEventsRow.eventName,
                                                                            'Event Loading ...',
                                                                          ),
                                                                          style: FlutterFlowTheme.of(context)
                                                                              .titleLarge
                                                                              .override(
                                                                                font: GoogleFonts.interTight(
                                                                                  fontWeight: FontWeight.w600,
                                                                                  fontStyle: FlutterFlowTheme.of(context).titleLarge.fontStyle,
                                                                                ),
                                                                                fontSize: 16.0,
                                                                                letterSpacing: 0.0,
                                                                                fontWeight: FontWeight.w600,
                                                                                fontStyle: FlutterFlowTheme.of(context).titleLarge.fontStyle,
                                                                              ),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                                Padding(
                                                                  padding: EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          0.0,
                                                                          8.0,
                                                                          0.0,
                                                                          0.0),
                                                                  child: Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .max,
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .calendar_today,
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .accent2,
                                                                        size:
                                                                            16.0,
                                                                      ),
                                                                      Text(
                                                                        '${dateTimeFormat("yMMMd", cardEventsRow.eventStartDate)} - ${dateTimeFormat("yMMMd", cardEventsRow.eventEndDate)}',
                                                                        style: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .override(
                                                                              font: GoogleFonts.inter(
                                                                                fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                              ),
                                                                              color: FlutterFlowTheme.of(context).secondaryText,
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                              fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                            ),
                                                                      ),
                                                                    ].divide(SizedBox(
                                                                        width:
                                                                            8.0)),
                                                                  ),
                                                                ),
                                                                Padding(
                                                                  padding: EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          0.0,
                                                                          4.0,
                                                                          0.0,
                                                                          0.0),
                                                                  child: Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .max,
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .location_on,
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .accent2,
                                                                        size:
                                                                            16.0,
                                                                      ),
                                                                      Text(
                                                                        valueOrDefault<
                                                                            String>(
                                                                          cardEventsRow
                                                                              .raceEventLocation,
                                                                          'Loading ...',
                                                                        ),
                                                                        style: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .override(
                                                                              font: GoogleFonts.inter(
                                                                                fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                              ),
                                                                              color: FlutterFlowTheme.of(context).secondaryText,
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                              fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                            ),
                                                                      ),
                                                                    ].divide(SizedBox(
                                                                        width:
                                                                            8.0)),
                                                                  ),
                                                                ),
                                                                Padding(
                                                                  padding: EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          0.0,
                                                                          4.0,
                                                                          0.0,
                                                                          0.0),
                                                                  child: Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .max,
                                                                    crossAxisAlignment:
                                                                        CrossAxisAlignment
                                                                            .center,
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .groups_rounded,
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .accent2,
                                                                        size:
                                                                            16.0,
                                                                      ),
                                                                      Text(
                                                                        valueOrDefault<
                                                                            String>(
                                                                          listViewEventRegistrationsRow
                                                                              .teamName,
                                                                          'Loading ...',
                                                                        ),
                                                                        style: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .override(
                                                                              font: GoogleFonts.inter(
                                                                                fontWeight: FontWeight.normal,
                                                                                fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                              ),
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FontWeight.normal,
                                                                              fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                            ),
                                                                      ),
                                                                    ].divide(SizedBox(
                                                                        width:
                                                                            8.0)),
                                                                  ),
                                                                ),
                                                                Padding(
                                                                  padding: EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          0.0,
                                                                          4.0,
                                                                          0.0,
                                                                          0.0),
                                                                  child: Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .max,
                                                                    mainAxisAlignment:
                                                                        MainAxisAlignment
                                                                            .spaceBetween,
                                                                    children: [
                                                                      Container(
                                                                        decoration:
                                                                            BoxDecoration(),
                                                                        child:
                                                                            Row(
                                                                          mainAxisSize:
                                                                              MainAxisSize.max,
                                                                          children:
                                                                              [
                                                                            Icon(
                                                                              Icons.category,
                                                                              color: FlutterFlowTheme.of(context).accent2,
                                                                              size: 16.0,
                                                                            ),
                                                                            Text(
                                                                              valueOrDefault<String>(
                                                                                listViewEventRegistrationsRow.category,
                                                                                'Loading..',
                                                                              ),
                                                                              maxLines: 2,
                                                                              style: FlutterFlowTheme.of(context).titleMedium.override(
                                                                                    font: GoogleFonts.interTight(
                                                                                      fontWeight: FontWeight.w600,
                                                                                      fontStyle: FlutterFlowTheme.of(context).titleMedium.fontStyle,
                                                                                    ),
                                                                                    color: FlutterFlowTheme.of(context).error,
                                                                                    fontSize: 16.0,
                                                                                    letterSpacing: 0.0,
                                                                                    fontWeight: FontWeight.w600,
                                                                                    fontStyle: FlutterFlowTheme.of(context).titleMedium.fontStyle,
                                                                                  ),
                                                                              overflow: TextOverflow.visible,
                                                                            ),
                                                                          ].divide(SizedBox(width: 8.0)),
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                Align(
                                                                  alignment:
                                                                      AlignmentDirectional(
                                                                          1.0,
                                                                          0.0),
                                                                  child:
                                                                      Builder(
                                                                    builder:
                                                                        (context) {
                                                                      if (valueOrDefault<
                                                                          bool>(
                                                                        listViewEventRegistrationsRow.status ==
                                                                            'approved',
                                                                        false,
                                                                      )) {
                                                                        return Padding(
                                                                          padding: EdgeInsetsDirectional.fromSTEB(
                                                                              0.0,
                                                                              10.0,
                                                                              0.0,
                                                                              0.0),
                                                                          child:
                                                                              StatusChip(
                                                                            type:
                                                                                AppMessageType.success,
                                                                            icon:
                                                                                Icons.verified_rounded,
                                                                            label:
                                                                                'Approved — Go to Race Day',
                                                                            onTap:
                                                                                () {
                                                                              FFAppState().userChoosenEvent = cardEventsRow.eventUid ?? '';
                                                                              context.goNamed(
                                                                                UserHomePageWidget.routeName,
                                                                                queryParameters: {
                                                                                  'eventUID': serializeParam(
                                                                                    FFAppState().userChoosenEvent,
                                                                                    ParamType.String,
                                                                                  ),
                                                                                }.withoutNulls,
                                                                              );
                                                                            },
                                                                          ),
                                                                        );
                                                                      } else if (valueOrDefault<
                                                                          bool>(
                                                                        listViewEventRegistrationsRow.status ==
                                                                            'submitted',
                                                                        false,
                                                                      )) {
                                                                        return Padding(
                                                                          padding: EdgeInsetsDirectional.fromSTEB(
                                                                              0.0,
                                                                              10.0,
                                                                              0.0,
                                                                              0.0),
                                                                          child:
                                                                              FFButtonWidget(
                                                                            onPressed:
                                                                                () async {
                                                                              _model.selectedEventReg = await EventsTable().queryRows(
                                                                                queryFn: (q) => q.eqOrNull(
                                                                                  'event_uid',
                                                                                  listViewEventRegistrationsRow.eventId,
                                                                                ),
                                                                              );
                                                                              if (_model.selectedEventReg?.firstOrNull?.eventType == 'Karting_IAME') {
                                                                                context.pushNamed(
                                                                                  IameRegistrationWidget.routeName,
                                                                                  queryParameters: {
                                                                                    'eventID': serializeParam(
                                                                                      listViewEventRegistrationsRow.eventId,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'driverID': serializeParam(
                                                                                      listViewEventRegistrationsRow.driverId,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'category': serializeParam(
                                                                                      listViewEventRegistrationsRow.category,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'banner': serializeParam(
                                                                                      cardEventsRow.eventBanner,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'lateFeeDate': serializeParam(
                                                                                      cardEventsRow.evenLateFeeDate,
                                                                                      ParamType.DateTime,
                                                                                    ),
                                                                                    'eventpColour': serializeParam(
                                                                                      cardEventsRow.eventPColour,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'eventpText': serializeParam(
                                                                                      cardEventsRow.eventPText,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'paymentQR': serializeParam(
                                                                                      cardEventsRow.paymentQR,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                  }.withoutNulls,
                                                                                );
                                                                              } else if (_model.selectedEventReg?.firstOrNull?.eventType == 'Racing') {
                                                                                context.pushNamed(
                                                                                  JKRegistrationWidget.routeName,
                                                                                  queryParameters: {
                                                                                    'eventID': serializeParam(
                                                                                      listViewEventRegistrationsRow.eventId,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'driverID': serializeParam(
                                                                                      listViewEventRegistrationsRow.driverId,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'category': serializeParam(
                                                                                      listViewEventRegistrationsRow.category,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'banner': serializeParam(
                                                                                      cardEventsRow.eventBanner,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'eventpColour': serializeParam(
                                                                                      cardEventsRow.eventPColour,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'eventpText': serializeParam(
                                                                                      cardEventsRow.eventPText,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'enableNote': serializeParam(
                                                                                      false,
                                                                                      ParamType.bool,
                                                                                    ),
                                                                                    'isReadOnly': serializeParam(
                                                                                      true,
                                                                                      ParamType.bool,
                                                                                    ),
                                                                                  }.withoutNulls,
                                                                                );
                                                                              } else if (_model.selectedEventReg?.firstOrNull?.eventType == 'Karting') {
                                                                                context.pushNamed(
                                                                                  MecoRegistrationWidget.routeName,
                                                                                  queryParameters: {
                                                                                    'eventID': serializeParam(
                                                                                      listViewEventRegistrationsRow.eventId,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'driverID': serializeParam(
                                                                                      listViewEventRegistrationsRow.driverId,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'category': serializeParam(
                                                                                      listViewEventRegistrationsRow.category,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'banner': serializeParam(
                                                                                      cardEventsRow.eventBanner,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'lateFeeDate': serializeParam(
                                                                                      cardEventsRow.evenLateFeeDate,
                                                                                      ParamType.DateTime,
                                                                                    ),
                                                                                    'eventpColour': serializeParam(
                                                                                      cardEventsRow.eventPColour,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'eventpText': serializeParam(
                                                                                      cardEventsRow.eventPText,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'eventNote': serializeParam(
                                                                                      cardEventsRow.eventNotes,
                                                                                      ParamType.String,
                                                                                    ),
                                                                                    'enableNote': serializeParam(
                                                                                      cardEventsRow.noteEnable,
                                                                                      ParamType.bool,
                                                                                    ),
                                                                                  }.withoutNulls,
                                                                                );
                                                                              }

                                                                              safeSetState(() {});
                                                                            },
                                                                            text:
                                                                                'View Registration',
                                                                            icon:
                                                                                Icon(
                                                                              Icons.auto_stories,
                                                                              size: 15.0,
                                                                            ),
                                                                            options:
                                                                                FFButtonOptions(
                                                                              height: 30.0,
                                                                              padding: EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
                                                                              iconPadding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
                                                                              color: FlutterFlowTheme.of(context).success,
                                                                              textStyle: FlutterFlowTheme.of(context).titleSmall.override(
                                                                                    font: GoogleFonts.interTight(
                                                                                      fontWeight: FontWeight.w500,
                                                                                      fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                                    ),
                                                                                    color: FlutterFlowTheme.of(context).primaryText,
                                                                                    fontSize: 12.0,
                                                                                    letterSpacing: 0.0,
                                                                                    fontWeight: FontWeight.w500,
                                                                                    fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                                  ),
                                                                              elevation: 10.0,
                                                                              borderRadius: BorderRadius.circular(8.0),
                                                                            ),
                                                                          ),
                                                                        );
                                                                      } else if (valueOrDefault<
                                                                          bool>(
                                                                        listViewEventRegistrationsRow.status ==
                                                                            'rejected',
                                                                        false,
                                                                      )) {
                                                                        return Padding(
                                                                          padding: EdgeInsetsDirectional.fromSTEB(
                                                                              0.0,
                                                                              10.0,
                                                                              0.0,
                                                                              0.0),
                                                                          child:
                                                                              StatusChip(
                                                                            type:
                                                                                AppMessageType.error,
                                                                            icon:
                                                                                Icons.block_rounded,
                                                                            label:
                                                                                'Rejected / Withdrawn',
                                                                          ),
                                                                        );
                                                                      } else if (!registrationOpen(
                                                                          cardEventsRow.eventRegEndDate)) {
                                                                        // Unfinished entry after the deadline:
                                                                        // say why there is no button (2026-12-19).
                                                                        return Padding(
                                                                          padding: EdgeInsetsDirectional.fromSTEB(
                                                                              0.0,
                                                                              10.0,
                                                                              0.0,
                                                                              0.0),
                                                                          child:
                                                                              StatusChip(
                                                                            type:
                                                                                AppMessageType.error,
                                                                            icon:
                                                                                Icons.event_busy_rounded,
                                                                            label:
                                                                                kRegistrationClosedLabel,
                                                                          ),
                                                                        );
                                                                      } else {
                                                                        return Padding(
                                                                            padding: EdgeInsetsDirectional.fromSTEB(
                                                                                0.0,
                                                                                10.0,
                                                                                0.0,
                                                                                0.0),
                                                                            child:
                                                                                FFButtonWidget(
                                                                              onPressed: () async {
                                                                                // The card's event is the same row
                                                                                // (event_uid == registration event_id),
                                                                                // so no second query (M14).
                                                                                final eventType = cardEventsRow.eventType;
                                                                                if (eventType == 'Karting_IAME') {
                                                                                  context.pushNamed(
                                                                                    IameRegistrationWidget.routeName,
                                                                                    queryParameters: {
                                                                                      'eventID': serializeParam(
                                                                                        listViewEventRegistrationsRow.eventId,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'driverID': serializeParam(
                                                                                        listViewEventRegistrationsRow.driverId,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'category': serializeParam(
                                                                                        listViewEventRegistrationsRow.category,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'banner': serializeParam(
                                                                                        cardEventsRow.eventBanner,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'lateFeeDate': serializeParam(
                                                                                        cardEventsRow.evenLateFeeDate,
                                                                                        ParamType.DateTime,
                                                                                      ),
                                                                                      'eventpColour': serializeParam(
                                                                                        cardEventsRow.eventPColour,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'eventpText': serializeParam(
                                                                                        cardEventsRow.eventPText,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'paymentQR': serializeParam(
                                                                                        cardEventsRow.paymentQR,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                    }.withoutNulls,
                                                                                  );
                                                                                } else if (eventType == 'Racing') {
                                                                                  context.pushNamed(
                                                                                    JKRegistrationWidget.routeName,
                                                                                    queryParameters: {
                                                                                      'eventID': serializeParam(
                                                                                        listViewEventRegistrationsRow.eventId,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'driverID': serializeParam(
                                                                                        listViewEventRegistrationsRow.driverId,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'category': serializeParam(
                                                                                        listViewEventRegistrationsRow.category,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'banner': serializeParam(
                                                                                        cardEventsRow.eventBanner,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'eventpColour': serializeParam(
                                                                                        cardEventsRow.eventPColour,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'eventpText': serializeParam(
                                                                                        cardEventsRow.eventPText,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'enableNote': serializeParam(
                                                                                        false,
                                                                                        ParamType.bool,
                                                                                      ),
                                                                                      'isReadOnly': serializeParam(
                                                                                        false,
                                                                                        ParamType.bool,
                                                                                      ),
                                                                                    }.withoutNulls,
                                                                                  );
                                                                                } else if (eventType == 'Karting') {
                                                                                  context.pushNamed(
                                                                                    MecoRegistrationWidget.routeName,
                                                                                    queryParameters: {
                                                                                      'eventID': serializeParam(
                                                                                        listViewEventRegistrationsRow.eventId,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'driverID': serializeParam(
                                                                                        listViewEventRegistrationsRow.driverId,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'category': serializeParam(
                                                                                        listViewEventRegistrationsRow.category,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'banner': serializeParam(
                                                                                        cardEventsRow.eventBanner,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'lateFeeDate': serializeParam(
                                                                                        cardEventsRow.evenLateFeeDate,
                                                                                        ParamType.DateTime,
                                                                                      ),
                                                                                      'eventpColour': serializeParam(
                                                                                        cardEventsRow.eventPColour,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'eventpText': serializeParam(
                                                                                        cardEventsRow.eventPText,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'eventNote': serializeParam(
                                                                                        cardEventsRow.eventNotes,
                                                                                        ParamType.String,
                                                                                      ),
                                                                                      'enableNote': serializeParam(
                                                                                        cardEventsRow.noteEnable,
                                                                                        ParamType.bool,
                                                                                      ),
                                                                                    }.withoutNulls,
                                                                                  );
                                                                                } else {
                                                                                  // No entry form for this event type:
                                                                                  // never fall back to the MECO form (M14).
                                                                                  showAppMessage(
                                                                                    context,
                                                                                    kEntryFormUnknownMessage,
                                                                                    type: AppMessageType.info,
                                                                                  );
                                                                                }

                                                                                safeSetState(() {});
                                                                              },
                                                                              text: 'Continue Registration',
                                                                              icon: Icon(
                                                                                Icons.send,
                                                                                size: 15.0,
                                                                              ),
                                                                              options: FFButtonOptions(
                                                                                height: 30.0,
                                                                                padding: EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
                                                                                iconPadding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
                                                                                color: FlutterFlowTheme.of(context).primaryBackground,
                                                                                textStyle: FlutterFlowTheme.of(context).titleSmall.override(
                                                                                      font: GoogleFonts.interTight(
                                                                                        fontWeight: FontWeight.w500,
                                                                                        fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                                      ),
                                                                                      color: FlutterFlowTheme.of(context).tertiary,
                                                                                      fontSize: 12.0,
                                                                                      letterSpacing: 0.0,
                                                                                      fontWeight: FontWeight.w500,
                                                                                      fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                                    ),
                                                                                elevation: 10.0,
                                                                                borderSide: BorderSide(
                                                                                  color: FlutterFlowTheme.of(context).alternate,
                                                                                  width: 2.0,
                                                                                ),
                                                                                borderRadius: BorderRadius.circular(8.0),
                                                                                hoverColor: FlutterFlowTheme.of(context).success,
                                                                              ),
                                                                            ),
                                                                        );
                                                                      }
                                                                    },
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    );
                                                  },
                                                );
                                              },
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: double.infinity,
                                      height: 100.0,
                                      decoration: BoxDecoration(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: AlignmentDirectional(0.0, 1.0),
                    child: wrapWithModel(
                      model: _model.driverNavBarModel,
                      updateCallback: () => safeSetState(() {}),
                      child: DriverNavBarWidget(current: DriverTab.events),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
