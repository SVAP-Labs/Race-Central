import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/flutter_flow/app_motion.dart';
import '/components/app_message.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/flutter_flow/form_field_controller.dart';
import '/pages/user_pages/function_pages/results/result_row/result_row_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'race_results_model.dart';
export 'race_results_model.dart';

/// Create a page which display the Race results .
///
/// The page shall have a drop down for Category , Race and a go button .
class RaceResultsWidget extends StatefulWidget {
  const RaceResultsWidget({
    super.key,
    required this.eventID,
  });

  final String? eventID;

  static String routeName = 'raceResults';
  static String routePath = '/raceResults';

  @override
  State<RaceResultsWidget> createState() => _RaceResultsWidgetState();
}

class _RaceResultsWidgetState extends State<RaceResultsWidget> {
  late RaceResultsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  /// Event row for the E3 "results published" gate, loaded once (E7).
  Future<List<EventsRow>>? _eventFuture;
  /// Categories of the event; created once results are published.
  Future<List<EventCategoriesRow>>? _categoriesFuture;
  /// Races of [_racesCategory]; replaced when the category changes.
  Future<List<EventRacesRow>>? _racesFuture;
  String? _racesCategory;
  /// True after a search ran (picks the empty-list text).
  bool _searched = false;
  bool _searching = false;

  Future<List<EventsRow>> _loadEvent() => EventsTable().queryRows(
        queryFn: (q) => q.eq(
          'event_uid',
          widget.eventID!,
        ),
        limit: 1,
      );

  Future<List<EventCategoriesRow>> _loadCategories() =>
      EventCategoriesTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventID!,
            )
            .order('category_order', ascending: true),
      );

  Future<List<EventRacesRow>> _racesFor(String categoryId) {
    if (_racesFuture == null || _racesCategory != categoryId) {
      _racesCategory = categoryId;
      _racesFuture = EventRacesTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventID!,
            )
            .eq(
              'category_id',
              categoryId,
            ),
      );
    }
    return _racesFuture!;
  }

  void _retryAll() => safeSetState(() {
        _eventFuture = _loadEvent();
        _categoriesFuture = null;
        _racesFuture = null;
      });

  /// E2: runs the results search only for a picked category + race; never
  /// queries with a dropped filter.
  Future<void> _searchResults() async {
    if (_searching) {
      return;
    }
    final block = resultsSearchBlockMessage(
      categoryId: _model.categoryDropdownValue,
      raceName: _model.raceDropdownValue,
    );
    if (block != null) {
      showAppMessage(context, block, type: AppMessageType.info);
      return;
    }
    _searching = true;
    try {
      _model.quereidRaceID = await EventRacesTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventID!,
            )
            .eq(
              'category_id',
              _model.categoryDropdownValue!,
            )
            .eq(
              'race_name',
              _model.raceDropdownValue!,
            ),
      );
      final raceId = _model.quereidRaceID?.firstOrNull?.id;
      if (raceId == null) {
        _model.fetchedResults = [];
        _model.psResultsFetchec = [];
        _searched = true;
        safeSetState(() {});
        if (mounted) {
          showAppMessage(context, kResultsRaceNotFoundMessage,
              type: AppMessageType.info);
        }
        return;
      }
      _model.fetchedResults = await RaceResultsTable().queryRows(
        queryFn: (q) => q
            .eq(
              'race_id',
              raceId,
            )
            .order('finish_position', ascending: true),
      );
      _model.psResultsFetchec =
          _model.fetchedResults!.toList().cast<RaceResultsRow>();
      _searched = true;
      safeSetState(() {});
    } catch (_) {
      if (mounted) {
        showAppMessage(context, kResultsLoadFailedMessage);
      }
    } finally {
      _searching = false;
    }
  }

  Widget _statusBody(Widget child) =>
      SafeArea(child: EventInfoMessageBody(child: child));

  /// E1 + E3 + E6: missing id / load error / unpublished results replace
  /// the whole search area; [content] only when results are published.
  Widget _gate(Widget Function() content) {
    if (_eventFuture == null) {
      return _statusBody(const EventInfoMissingState());
    }
    return FutureBuilder<List<EventsRow>>(
      future: _eventFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _statusBody(EventInfoErrorState(onRetry: _retryAll));
        }
        if (!snapshot.hasData) {
          return const EventInfoLoading();
        }
        final event = snapshot.data!.firstOrNull;
        if (event == null) {
          return _statusBody(const EventInfoMissingState());
        }
        // User 2026-12-06: `results_published` is NOT used — whatever result
        // rows exist are shown; a race without rows says "yet to be published".
        _categoriesFuture ??= _loadCategories();
        return content();
      },
    );
  }

  /// Small Retry button for a dropdown whose options failed to load.
  Widget _dropdownRetry(VoidCallback onRetry) => Center(
        child: FFButtonWidget(
          onPressed: onRetry,
          text: 'Retry',
          icon: Icon(Icons.refresh_rounded, size: 18.0),
          options: FFButtonOptions(
            height: 40.0,
            padding: EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
            iconColor: FlutterFlowTheme.of(context).primaryText,
            color: FlutterFlowTheme.of(context).secondaryBackground,
            textStyle: FlutterFlowTheme.of(context).titleSmall.override(
                  color: FlutterFlowTheme.of(context).primaryText,
                  letterSpacing: 0.0,
                ),
            elevation: 0.0,
            borderSide: BorderSide(
              color: FlutterFlowTheme.of(context).alternate,
            ),
            borderRadius: BorderRadius.circular(16.0),
          ),
        ),
      );

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => RaceResultsModel());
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
          automaticallyImplyLeading: true,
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
            'Race Results',
            style: FlutterFlowTheme.of(context).bodyMedium.override(
                  font: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontStyle:
                        FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                  ),
                  fontSize: 24.0,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w600,
                  fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                ),
          ),
          actions: [],
          centerTitle: true,
          elevation: 10.0,
        ),
        body: _gate(() => Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(0.0, 10.0, 0.0, 0.0),
              child: Material(
                color: Colors.transparent,
                elevation: 20.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22.0),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: FlutterFlowTheme.of(context).secondaryBackground,
                    borderRadius: BorderRadius.circular(22.0),
                    shape: BoxShape.rectangle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Container(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                'Official Classification *',
                                style: FlutterFlowTheme.of(context)
                                    .bodySmall
                                    .override(
                                      font: GoogleFonts.inter(
                                        fontWeight: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .fontWeight,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .fontStyle,
                                      ),
                                      color: FlutterFlowTheme.of(context)
                                          .secondaryText,
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontStyle,
                                      lineHeight: 1.4,
                                    ),
                              ),
                            ],
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.max,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child:
                                        FutureBuilder<List<EventCategoriesRow>>(
                                      future: _categoriesFuture,
                                      builder: (context, snapshot) {
                                        if (snapshot.hasError) {
                                          return _dropdownRetry(() =>
                                              safeSetState(() =>
                                                  _categoriesFuture =
                                                      _loadCategories()));
                                        }
                                        // Customize what your widget looks like when it's loading.
                                        if (!snapshot.hasData) {
                                          return Center(
                                            child: SizedBox(
                                              width: 40.0,
                                              height: 40.0,
                                              child: SpinKitWave(
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primary,
                                                size: 40.0,
                                              ),
                                            ),
                                          );
                                        }
                                        List<EventCategoriesRow>
                                            categoryDropdownEventCategoriesRowList =
                                            snapshot.data!;

                                        return FlutterFlowDropDown<String>(
                                          controller: _model
                                                  .categoryDropdownValueController ??=
                                              FormFieldController<String>(
                                            // E2: no category picked at start.
                                            _model.categoryDropdownValue,
                                          ),
                                          options: List<String>.from(
                                              categoryDropdownEventCategoriesRowList
                                                  .map((e) => e.id)
                                                  .withoutNulls
                                                  .toList()),
                                          optionLabels:
                                              categoryDropdownEventCategoriesRowList
                                                  .map((e) => e.categoryName)
                                                  .toList(),
                                          onChanged: (val) => safeSetState(() {
                                            if (val ==
                                                _model.categoryDropdownValue) {
                                              return;
                                            }
                                            _model.categoryDropdownValue = val;
                                            // E2: a new category clears the
                                            // race and the shown results.
                                            _model.raceDropdownValue = null;
                                            _model.raceDropdownValueController =
                                                null;
                                            _model.psResultsFetchec = [];
                                            _searched = false;
                                          }),
                                          width: 200.0,
                                          height: 40.0,
                                          textStyle: FlutterFlowTheme.of(
                                                  context)
                                              .bodyMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontWeight,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .bodyMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                                lineHeight: 1.4,
                                              ),
                                          hintText: 'Category',
                                          icon: Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: FlutterFlowTheme.of(context)
                                                .secondaryText,
                                            size: 24.0,
                                          ),
                                          fillColor:
                                              FlutterFlowTheme.of(context)
                                                  .secondaryBackground,
                                          elevation: 2.0,
                                          borderColor:
                                              FlutterFlowTheme.of(context)
                                                  .alternate,
                                          borderWidth: 1.0,
                                          borderRadius: 16.0,
                                          margin:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  16.0, 0.0, 16.0, 0.0),
                                          hidesUnderline: true,
                                          isOverButton: false,
                                          isSearchable: false,
                                          isMultiSelect: false,
                                          labelText: 'Category',
                                          labelTextStyle: FlutterFlowTheme.of(
                                                  context)
                                              .labelMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontWeight,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                                letterSpacing: 0.0,
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontStyle,
                                                lineHeight: 1.4,
                                              ),
                                        );
                                      },
                                    ),
                                  ),
                                  if (valueOrDefault<bool>(
                                    _model.categoryDropdownValue != null &&
                                        _model.categoryDropdownValue != '',
                                    false,
                                  ))
                                    Expanded(
                                      flex: 1,
                                      child: FutureBuilder<List<EventRacesRow>>(
                                        // New dropdown per category, so the
                                        // cleared race never lingers.
                                        key: ValueKey(
                                            'races-${_model.categoryDropdownValue}'),
                                        future: _racesFor(
                                            _model.categoryDropdownValue!),
                                        builder: (context, snapshot) {
                                          if (snapshot.hasError) {
                                            return _dropdownRetry(() =>
                                                safeSetState(
                                                    () => _racesFuture = null));
                                          }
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
                                          List<EventRacesRow>
                                              raceDropdownEventRacesRowList =
                                              snapshot.data!;

                                          return FlutterFlowDropDown<String>(
                                            controller: _model
                                                    .raceDropdownValueController ??=
                                                FormFieldController<String>(
                                                    null),
                                            options:
                                                raceDropdownEventRacesRowList
                                                    .map((e) => e.raceName)
                                                    .toList(),
                                            onChanged: (val) => safeSetState(
                                                () => _model.raceDropdownValue =
                                                    val),
                                            width: 200.0,
                                            height: 40.0,
                                            textStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .override(
                                                      font: GoogleFonts.inter(
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                      letterSpacing: 0.0,
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                      lineHeight: 1.4,
                                                    ),
                                            hintText: 'Race',
                                            icon: Icon(
                                              Icons.keyboard_arrow_down_rounded,
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryText,
                                              size: 24.0,
                                            ),
                                            fillColor:
                                                FlutterFlowTheme.of(context)
                                                    .secondaryBackground,
                                            elevation: 2.0,
                                            borderColor:
                                                FlutterFlowTheme.of(context)
                                                    .alternate,
                                            borderWidth: 1.0,
                                            borderRadius: 16.0,
                                            margin:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    16.0, 0.0, 16.0, 0.0),
                                            hidesUnderline: true,
                                            isOverButton: false,
                                            isSearchable: false,
                                            isMultiSelect: false,
                                            labelText: 'Race',
                                            labelTextStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelMedium
                                                    .override(
                                                      font: GoogleFonts.inter(
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontStyle,
                                                      ),
                                                      letterSpacing: 0.0,
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelMedium
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelMedium
                                                              .fontStyle,
                                                      lineHeight: 1.4,
                                                    ),
                                          );
                                        },
                                      ),
                                    ),
                                  FlutterFlowIconButton(
                                    borderRadius: 8.0,
                                    buttonSize: 40.0,
                                    fillColor:
                                        FlutterFlowTheme.of(context).primary,
                                    icon: Icon(
                                      Icons.content_paste_search_sharp,
                                      color:
                                          FlutterFlowTheme.of(context).accent1,
                                      size: 24.0,
                                    ),
                                    onPressed: _searchResults,
                                  ),
                                ].divide(SizedBox(width: 16.0)),
                              ),
                            ].divide(SizedBox(height: 16.0)),
                          ),
                        ].divide(SizedBox(height: 24.0)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Container(
                          child: SingleChildScrollView(
                            primary: false,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      16.0, 0.0, 16.0, 0.0),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        'POS / DRIVER',
                                        style: FlutterFlowTheme.of(context)
                                            .labelSmall
                                            .override(
                                              font: GoogleFonts.inter(
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryText,
                                              letterSpacing: 0.0,
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontStyle,
                                              lineHeight: 1.4,
                                            ),
                                      ),
                                      Text(
                                        'Comp. No',
                                        style: FlutterFlowTheme.of(context)
                                            .labelSmall
                                            .override(
                                              font: GoogleFonts.inter(
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelSmall
                                                        .fontStyle,
                                              ),
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .secondaryText,
                                              letterSpacing: 0.0,
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelSmall
                                                      .fontStyle,
                                              lineHeight: 1.4,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Builder(
                                  builder: (context) {
                                    final listofDriver =
                                        _model.psResultsFetchec.toList();
                                    if (listofDriver.isEmpty) {
                                      return _searched
                                          ? const AppEmptyState(
                                              icon: Icons.emoji_events_outlined,
                                              title: kResultsNoneTitle,
                                              message: kResultsNoneMessage,
                                            )
                                          : const AppEmptyState(
                                              icon: Icons
                                                  .content_paste_search_rounded,
                                              title: kResultsChooseTitle,
                                              message: kResultsChooseMessage,
                                            );
                                    }

                                    return ListView.separated(
                                      padding: EdgeInsets.zero,
                                      primary: false,
                                      shrinkWrap: true,
                                      scrollDirection: Axis.vertical,
                                      itemCount: listofDriver.length,
                                      separatorBuilder: (_, __) =>
                                          SizedBox(height: 3.0),
                                      itemBuilder:
                                          (context, listofDriverIndex) {
                                        final listofDriverItem =
                                            listofDriver[listofDriverIndex];
                                        return ResultRowWidget(
                                          key: Key(
                                              'Keysnj_${listofDriverIndex}_of_${listofDriver.length}'),
                                          rank: listofDriverItem.finishPosition,
                                          isPodium: true,
                                          driver: listofDriverItem.driverName,
                                          team: '-',
                                          compNo: listofDriverItem.entryNumber
                                              ?.toString(),
                                        ).listEntrance(
                                            context, listofDriverIndex);
                                      },
                                    );
                                  },
                                ),
                              ].divide(SizedBox(height: 8.0)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: FlutterFlowTheme.of(context).secondaryBackground,
                shape: BoxShape.rectangle,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 1.0,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).alternate,
                      shape: BoxShape.rectangle,
                    ),
                  ),
                  Padding(
                    padding:
                        EdgeInsetsDirectional.fromSTEB(24.0, 16.0, 24.0, 16.0),
                    child: Container(),
                  ),
                ],
              ),
            ),
          ],
        )),
      ),
    );
  }
}
