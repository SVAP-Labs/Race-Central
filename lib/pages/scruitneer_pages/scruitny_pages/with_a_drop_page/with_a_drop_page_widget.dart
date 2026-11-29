import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_message.dart';
import '/components/pull_to_refresh.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_styled_border.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:simple_gradient_text/simple_gradient_text.dart';
import 'hub_form_launcher.dart';
import 'scrutiny_hub_data.dart';
import 'scrutiny_hub_helpers.dart';
import 'with_a_drop_page_model.dart';
export 'with_a_drop_page_model.dart';

/// Create a Page with a drop down as Driver or Karting and another Drop down
/// as OK/NOK and a Search button .
///
/// On Clicking Search Button it shows list of Result which contains #Number ,
/// Name , ReviewStatus
class WithADropPageWidget extends StatefulWidget {
  const WithADropPageWidget({
    super.key,
    required this.eventID,
    required this.champshipID,
  });

  final String? eventID;
  final String? champshipID;

  static String routeName = 'WithADropPage';
  static String routePath = '/ScrutinySummary';

  @override
  State<WithADropPageWidget> createState() => _WithADropPageWidgetState();
}

class _WithADropPageWidgetState extends State<WithADropPageWidget> {
  late WithADropPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => WithADropPageModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void didUpdateWidget(covariant WithADropPageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Called by the router when navigation changes the stack, incl. web
    // browser BACK from a form, which never completes the push future (B2).
    // Allow opening a form again and reload so cards show the new status.
    _formLauncher.end();
    unawaited(_reloadAfterForm(quiet: true));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Opens scrutiny forms without awaiting the push (B2).
  final _formLauncher = HubFormLauncher();

  /// Reload in progress (back-arrow return + didUpdateWidget share one).
  Future<void>? _reloadInFlight;

  /// Current filters of the list (null = ALL).
  ScrutinyHubFilter get _filter => ScrutinyHubFilter(
        eventId: widget.eventID,
        team: _model.psSelectedTeam,
        scrutineerOK: _model.psSelectedStatus,
        category: _model.psCategory,
      );

  /// Pull-to-refresh: reload the entries and the dropdown options; keep the
  /// current list if it fails.
  Future<void> _refreshPage() async {
    try {
      await _model.hub.refresh();
      if (mounted) {
        safeSetState(() {
          _model.teamsFuture = null;
          _model.categoriesFuture = null;
        });
      }
    } catch (_) {
      if (mounted) {
        showAppMessage(context, "Couldn't refresh. Check your connection.");
      }
    }
  }

  /// Back from a scrutiny form: reload so the cards show the new status.
  /// Keeps the current list if it fails ([quiet]: without a message, used by
  /// the didUpdateWidget hook). Concurrent calls share one reload.
  Future<void> _reloadAfterForm({bool quiet = false}) =>
      _reloadInFlight ??= _reload(quiet).whenComplete(() {
        _reloadInFlight = null;
      });

  Future<void> _reload(bool quiet) async {
    try {
      await _model.hub.refresh();
    } catch (_) {
      if (mounted && !quiet) {
        showAppMessage(
          context,
          "Couldn't update the list. Pull down to try again.",
        );
      }
    }
    if (mounted) {
      safeSetState(() {});
    }
  }

  /// Opens the form chosen by [resolveTarget] (route name + query params, or
  /// null = open nothing). One form at a time; the push is NOT awaited here,
  /// so the button never stays on its spinner (B2). Reloads on return.
  Future<void> _openForm(
    Future<(String, Map<String, String>)?> Function() resolveTarget,
  ) async {
    if (!_formLauncher.tryBegin()) {
      return;
    }
    (String, Map<String, String>)? target;
    try {
      target = await resolveTarget();
    } catch (_) {
      target = null;
    }
    if (target == null || !mounted) {
      _formLauncher.end();
      return;
    }
    final (routeName, params) = target;
    _formLauncher.pushThen(
      () => context.pushNamed(routeName, queryParameters: params),
      () {
        if (mounted) {
          unawaited(_reloadAfterForm());
        }
      },
    );
  }

  /// Type of THIS event's category (event_categories), same source as the
  /// entry form (C7). Null when it could not be loaded (message shown).
  Future<List<EventCategoriesRow>?> _queryEventCategory(
      EventRegistrationsRow entry) async {
    try {
      return await EventCategoriesTable().queryRows(
        queryFn: (q) => q
            .eqOrNull(
              'event_id',
              entry.eventId,
            )
            .eqOrNull(
              'category_name',
              entry.category,
            ),
      );
    } catch (_) {
      if (mounted) {
        showAppMessage(context, kCategoryLoadFailedMessage);
      }
      return null;
    }
  }

  /// Driver Scrutiny button: opens the form for the category type; unknown
  /// or empty type → message, no form (H2). Reloads the list on return (H3).
  Future<void> _openDriverScrutiny(EventRegistrationsRow entry) =>
      _openForm(() => _driverScrutinyTarget(entry));

  Future<(String, Map<String, String>)?> _driverScrutinyTarget(
      EventRegistrationsRow entry) async {
    final rows = await _queryEventCategory(entry);
    if (rows == null || !mounted) {
      return null;
    }
    _model.queriedEventCategory = rows;
    final form = driverScrutinyFormFor(rows.firstOrNull?.categoryType);
    if (form == null) {
      showAppMessage(context, kCategoryTypeMissingMessage);
      return null;
    }
    final routeName = switch (form) {
      DriverScrutinyForm.kart => KartDriverScrutinycheckWidget.routeName,
      DriverScrutinyForm.adult => AdultDriverScrutinycheckWidget.routeName,
      DriverScrutinyForm.twoWheel =>
        TwoWheelDriverScrutinycheckWidget.routeName,
    };
    return (
      routeName,
      {
        'driverScrutinyID': serializeParam(
          entry.driverScrutinyId,
          ParamType.String,
        ),
        'eventRegID': serializeParam(
          entry.id,
          ParamType.String,
        ),
        'pCategory': serializeParam(
          entry.category,
          ParamType.String,
        ),
      }.withoutNulls,
    );
  }

  /// Vehicle Scrutiny button: opens the form for the category type with the
  /// same parameters as before; unknown or empty type → message, no form
  /// (H2, it used to fall back to the kart form). Reloads on return (H3).
  Future<void> _openVehicleScrutiny(EventRegistrationsRow entry) =>
      _openForm(() => _vehicleScrutinyTarget(entry));

  Future<(String, Map<String, String>)?> _vehicleScrutinyTarget(
      EventRegistrationsRow entry) async {
    final rows = await _queryEventCategory(entry);
    if (rows == null || !mounted) {
      return null;
    }
    _model.queriedEventCategoryVheicle = rows;
    final category = rows.firstOrNull;
    final form = vehicleScrutinyFormFor(category?.categoryType);
    if (form == null) {
      showAppMessage(context, kCategoryTypeMissingMessage);
      return null;
    }
    final kartScrutinyID = serializeParam(
      entry.kartScrutinyId,
      ParamType.String,
    );
    final eventRegistrationID = serializeParam(
      entry.id,
      ParamType.String,
    );
    final categoryParam = serializeParam(
      entry.category,
      ParamType.String,
    );
    final driverScrutinyID = serializeParam(
      entry.driverScrutinyId,
      ParamType.String,
    );
    final isTurboAllowed = serializeParam(
      category?.isTurboAllowed,
      ParamType.bool,
    );
    final (String routeName, Map<String, String?> params) = switch (form) {
      VehicleScrutinyForm.touring => (
          TouringVehicleScrutinyWidget.routeName,
          {
            'kartScrutinyID': kartScrutinyID,
            'eventRegistrationID': eventRegistrationID,
            'category': categoryParam,
            'driverScrutinyID': driverScrutinyID,
            'isTurboAllowed': isTurboAllowed,
          },
        ),
      VehicleScrutinyForm.kart => (
          KartScrutinycheckWidget.routeName,
          {
            'kartScrutinyID': kartScrutinyID,
            'eventRegistrationID': eventRegistrationID,
            'driverScrutinyID': driverScrutinyID,
            'category': categoryParam,
          },
        ),
      VehicleScrutinyForm.openWheel => (
          OpenWheelVehicleScrutinyWidget.routeName,
          {
            'kartScrutinyID': kartScrutinyID,
            'eventRegistrationID': eventRegistrationID,
            'category': categoryParam,
            'driverScrutinyID': driverScrutinyID,
          },
        ),
      VehicleScrutinyForm.twoWheeler => (
          TwoWheelerScrutinyWidget.routeName,
          {
            'kartScrutinyID': kartScrutinyID,
            'eventRegistrationID': eventRegistrationID,
            'category': categoryParam,
            'driverScrutinyID': driverScrutinyID,
          },
        ),
      // No driverScrutinyID for the one-make 4W form (as before).
      VehicleScrutinyForm.onemake4w => (
          Onemake4WScrutinyFormWidget.routeName,
          {
            'kartScrutinyID': kartScrutinyID,
            'eventRegistrationID': eventRegistrationID,
            'category': categoryParam,
            'isTurboAllowed': isTurboAllowed,
          },
        ),
    };
    return (routeName, params.withoutNulls);
  }

  /// Download PDF / Xls: one sheet at a time (double-tap guard; the button
  /// also shows its spinner), message when the sheet could not be made.
  Future<void> _runSheet(
    Future<FFUploadedFile?> Function() makeSheet,
    void Function(FFUploadedFile? file) store,
    String failedMessage,
  ) async {
    if (_model.sheetBusy) {
      return;
    }
    _model.sheetBusy = true;
    try {
      final file = await makeSheet();
      store(file);
      if (file == null && mounted) {
        showAppMessage(context, failedMessage);
      }
    } catch (_) {
      if (mounted) {
        showAppMessage(context, failedMessage);
      }
    } finally {
      _model.sheetBusy = false;
      safeSetState(() {});
    }
  }

  /// Shown instead of the list when it could not be loaded (H4).
  Widget _listLoadError() => AppEmptyState(
        icon: Icons.error_outline_rounded,
        title: "Couldn't load the entries",
        message: 'Check your connection, then pull down to try again.',
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ScrutinyHubData>(
      future: _model.hub.forFilter(_filter),
      builder: (context, snapshot) {
        // Customize what your widget looks like when it's loading.
        if (!snapshot.hasData && !snapshot.hasError) {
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
        // Null when the list could not be loaded (H4): the page still shows
        // its filters and an error card that can be pulled to retry.
        final hubData = snapshot.data;
        List<EventRegistrationsRow> withADropPageEventRegistrationsRowList =
            hubData?.entries ?? [];

        return GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            appBar: AppBar(
              backgroundColor: FlutterFlowTheme.of(context).primary,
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
              title: GradientText(
                'Scrutiny Summary',
                style: FlutterFlowTheme.of(context).bodyMedium.override(
                      font: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontStyle:
                            FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                      ),
                      fontSize: 22.0,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                      fontStyle:
                          FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                    ),
                colors: [
                  FlutterFlowTheme.of(context).secondaryText,
                  FlutterFlowTheme.of(context).error,
                  FlutterFlowTheme.of(context).secondaryText
                ],
                gradientDirection: GradientDirection.ltr,
                gradientType: GradientType.linear,
              ),
              actions: [],
              centerTitle: true,
              elevation: 0.0,
            ),
            // Pull down to reload (also with a mouse on web), H3.
            body: PullToRefresh(
              onRefresh: _refreshPage,
              child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: MediaQuery.sizeOf(context).width * 1.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.rectangle,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Padding(
                              padding: EdgeInsets.all(4.0),
                              child: Container(
                                child: Padding(
                                  padding: EdgeInsetsDirectional.fromSTEB(
                                      0.0, 0.0, 0.0, 5.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          FutureBuilder<
                                              List<ChampionshipTeamsRow>>(
                                            future: _model.teamsFuture ??=
                                                ChampionshipTeamsTable()
                                                .queryRows(
                                              queryFn: (q) => q.eqOrNull(
                                                'chship_id',
                                                widget.champshipID,
                                              ),
                                            ),
                                            builder: (context, snapshot) {
                                              // Customize what your widget looks like when it's loading.
                                              if (!snapshot.hasData) {
                                                return Center(
                                                  child: SizedBox(
                                                    width: 40.0,
                                                    height: 40.0,
                                                    child: SpinKitWave(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      size: 40.0,
                                                    ),
                                                  ),
                                                );
                                              }
                                              List<ChampionshipTeamsRow>
                                                  teamDropdownChampionshipTeamsRowList =
                                                  snapshot.data!;

                                              return FlutterFlowDropDown<
                                                  String>(
                                                controller: _model
                                                        .teamDropdownValueController ??=
                                                    FormFieldController<String>(
                                                  _model.teamDropdownValue ??=
                                                      'ALL',
                                                ),
                                                options: functions.addAllToDropdown(
                                                    teamDropdownChampionshipTeamsRowList
                                                        .map((e) => e.teamName)
                                                        .toList(),
                                                    'ALL')!,
                                                onChanged: (val) async {
                                                  safeSetState(() => _model
                                                      .teamDropdownValue = val);
                                                  _model.psSelectedTeam =
                                                      _model.teamDropdownValue;
                                                  safeSetState(() {});
                                                  if (_model.psSelectedTeam ==
                                                      'ALL') {
                                                    _model.psSelectedTeam =
                                                        null;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                width:
                                                    MediaQuery.sizeOf(context)
                                                            .width *
                                                        0.5,
                                                height: 30.0,
                                                textStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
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
                                                hintText: 'Team',
                                                icon: Icon(
                                                  Icons
                                                      .keyboard_arrow_down_rounded,
                                                  color: FlutterFlowTheme.of(
                                                          context)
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
                                                margin: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        10.0, 0.0, 10.0, 0.0),
                                                hidesUnderline: true,
                                                isOverButton: false,
                                                isSearchable: false,
                                                isMultiSelect: false,
                                              );
                                            },
                                          ),
                                        ].divide(SizedBox(width: 20.0)),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.max,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          FutureBuilder<
                                              List<EventCategoriesRow>>(
                                            future: _model
                                                    .categoriesFuture ??=
                                                EventCategoriesTable()
                                                .queryRows(
                                              queryFn: (q) => q
                                                  .eqOrNull(
                                                    'event_id',
                                                    widget.eventID,
                                                  )
                                                  .order('category_order',
                                                      ascending: true),
                                            ),
                                            builder: (context, snapshot) {
                                              // Customize what your widget looks like when it's loading.
                                              if (!snapshot.hasData) {
                                                return Center(
                                                  child: SizedBox(
                                                    width: 40.0,
                                                    height: 40.0,
                                                    child: SpinKitWave(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      size: 40.0,
                                                    ),
                                                  ),
                                                );
                                              }
                                              List<EventCategoriesRow>
                                                  categoryDropDownEventCategoriesRowList =
                                                  snapshot.data!;

                                              return FlutterFlowDropDown<
                                                  String>(
                                                controller: _model
                                                        .categoryDropDownValueController ??=
                                                    FormFieldController<String>(
                                                        null),
                                                options: functions.addAllToDropdown(
                                                    categoryDropDownEventCategoriesRowList
                                                        .map((e) =>
                                                            e.categoryName)
                                                        .toList(),
                                                    'ALL')!,
                                                onChanged: (val) async {
                                                  safeSetState(() => _model
                                                          .categoryDropDownValue =
                                                      val);
                                                  if (_model
                                                          .categoryDropDownValue ==
                                                      'ALL') {
                                                    _model.psCategory = null;
                                                    safeSetState(() {});
                                                  } else {
                                                    _model.psCategory = _model
                                                        .categoryDropDownValue;
                                                    safeSetState(() {});
                                                  }
                                                },
                                                width: 200.0,
                                                height: 30.0,
                                                textStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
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
                                                        ),
                                                hintText: 'All Categories',
                                                icon: Icon(
                                                  Icons
                                                      .keyboard_arrow_down_rounded,
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .secondaryText,
                                                  size: 24.0,
                                                ),
                                                fillColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryBackground,
                                                elevation: 2.0,
                                                borderColor: Colors.transparent,
                                                borderWidth: 0.0,
                                                borderRadius: 16.0,
                                                margin: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        12.0, 0.0, 12.0, 0.0),
                                                hidesUnderline: true,
                                                isOverButton: false,
                                                isSearchable: false,
                                                isMultiSelect: false,
                                              );
                                            },
                                          ),
                                          Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 0.0, 5.0, 0.0),
                                            child: FlutterFlowDropDown<String>(
                                              controller: _model
                                                      .statusDropdownValueController ??=
                                                  FormFieldController<String>(
                                                _model.statusDropdownValue ??=
                                                    'ALL',
                                              ),
                                              options: List<String>.from(
                                                  ['ALL', 'TRUE', 'FALSE']),
                                              optionLabels: [
                                                'ALL',
                                                'OK',
                                                'Pending'
                                              ],
                                              onChanged: (val) async {
                                                safeSetState(() => _model
                                                    .statusDropdownValue = val);
                                                if (_model
                                                        .statusDropdownValue ==
                                                    'ALL') {
                                                  _model.psSelectedStatus =
                                                      null;
                                                  safeSetState(() {});
                                                } else {
                                                  _model.psSelectedStatus =
                                                      _model.statusDropdownValue ==
                                                              'TRUE'
                                                          ? true
                                                          : false;
                                                  safeSetState(() {});
                                                }
                                              },
                                              width: MediaQuery.sizeOf(context)
                                                      .width *
                                                  0.25,
                                              height: 30.0,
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
                                              hintText: 'NOK',
                                              icon: Icon(
                                                Icons
                                                    .keyboard_arrow_down_rounded,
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
                                              margin: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      16.0, 0.0, 16.0, 0.0),
                                              hidesUnderline: true,
                                              isOverButton: false,
                                              isSearchable: false,
                                              isMultiSelect: false,
                                            ),
                                          ),
                                        ].divide(SizedBox(width: 10.0)),
                                      ),
                                    ].divide(SizedBox(height: 8.0)),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              height: 1.0,
                              decoration: BoxDecoration(
                                color: FlutterFlowTheme.of(context).alternate,
                                shape: BoxShape.rectangle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SingleChildScrollView(
                        primary: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: EdgeInsets.all(10.0),
                              child: Container(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    0.0, 0.0, 10.0, 8.0),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Text(
                                                  'Total Entries',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .titleSmall
                                                      .override(
                                                        font: GoogleFonts
                                                            .interTight(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .titleSmall
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .titleSmall
                                                                  .fontStyle,
                                                        ),
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .secondaryText,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .titleSmall
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .titleSmall
                                                                .fontStyle,
                                                      ),
                                                ),
                                                Text(
                                                  hubData == null
                                                      ? '-'
                                                      : withADropPageEventRegistrationsRowList
                                                          .length
                                                          .toString(),
                                                  style: FlutterFlowTheme.of(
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
                                                ),
                                              ],
                                            ),
                                          ),
                                          Builder(
                                            builder: (context) {
                                              if (hubData == null) {
                                                return _listLoadError();
                                              }
                                              final driverList =
                                                  withADropPageEventRegistrationsRowList
                                                      .toList();

                                              return ListView.builder(
                                                padding: EdgeInsets.zero,
                                                primary: false,
                                                shrinkWrap: true,
                                                scrollDirection: Axis.vertical,
                                                itemCount: driverList.length,
                                                itemBuilder:
                                                    (context, driverListIndex) {
                                                  final driverListItem =
                                                      driverList[
                                                          driverListIndex];
                                                  // Name + remarks, loaded with the list (H8).
                                                  final cardDetails = hubData
                                                      .detailsFor(driverListItem);
                                                  return Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 0.0,
                                                                0.0, 12.0),
                                                    child: Container(
                                                      width: double.infinity,
                                                      decoration: BoxDecoration(
                                                        color: FlutterFlowTheme
                                                                .of(context)
                                                            .secondaryBackground,
                                                        boxShadow: [
                                                          BoxShadow(
                                                            blurRadius: 8.0,
                                                            color: Color(
                                                                0x1A000000),
                                                            offset: Offset(
                                                              0.0,
                                                              2.0,
                                                            ),
                                                          )
                                                        ],
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(16.0),
                                                      ),
                                                      child: Padding(
                                                        padding:
                                                            EdgeInsets.all(8.0),
                                                        child: Column(
                                                          mainAxisSize:
                                                              MainAxisSize.max,
                                                          children: [
                                                            Container(
                                                              width: double
                                                                  .infinity,
                                                              child: Stack(
                                                                children: [
                                                                  Padding(
                                                                    padding: EdgeInsetsDirectional
                                                                        .fromSTEB(
                                                                            5.0,
                                                                            0.0,
                                                                            5.0,
                                                                            5.0),
                                                                    child:
                                                                        Container(
                                                                      width: double
                                                                          .infinity,
                                                                      decoration:
                                                                          BoxDecoration(
                                                                        gradient:
                                                                            LinearGradient(
                                                                          colors: [
                                                                            FlutterFlowTheme.of(context).accent2,
                                                                            Color(0xFF34495E)
                                                                          ],
                                                                          stops: [
                                                                            0.0,
                                                                            1.0
                                                                          ],
                                                                          begin: AlignmentDirectional(
                                                                              1.0,
                                                                              0.0),
                                                                          end: AlignmentDirectional(
                                                                              -1.0,
                                                                              0),
                                                                        ),
                                                                        borderRadius:
                                                                            BorderRadius.circular(8.0),
                                                                      ),
                                                                      child:
                                                                          Row(
                                                                        mainAxisSize:
                                                                            MainAxisSize.max,
                                                                        mainAxisAlignment:
                                                                            MainAxisAlignment.spaceBetween,
                                                                        crossAxisAlignment:
                                                                            CrossAxisAlignment.center,
                                                                        children: [
                                                                          Row(
                                                                            mainAxisSize:
                                                                                MainAxisSize.max,
                                                                            children:
                                                                                [
                                                                              Material(
                                                                                color: Colors.transparent,
                                                                                elevation: 10.0,
                                                                                shape: RoundedRectangleBorder(
                                                                                  borderRadius: BorderRadius.circular(10.0),
                                                                                ),
                                                                                child: Container(
                                                                                  width: 70.0,
                                                                                  height: 44.0,
                                                                                  decoration: BoxDecoration(
                                                                                    color: valueOrDefault<Color>(
                                                                                      (driverListItem.driverOK ?? false) && (driverListItem.kartOK ?? false) ? FlutterFlowTheme.of(context).success : Color(0xFF34495E),
                                                                                      Color(0xFF34495E),
                                                                                    ),
                                                                                    borderRadius: BorderRadius.circular(10.0),
                                                                                    border: FlutterFlowStyledBorder(
                                                                                      side: BorderSide(
                                                                                        color: Color(0xFFA8A8A8),
                                                                                      ),
                                                                                      style: FlutterFlowDashStyle.dotted,
                                                                                      dashGap: 4.0,
                                                                                    ),
                                                                                  ),
                                                                                  child: Align(
                                                                                    alignment: AlignmentDirectional(0.0, 0.0),
                                                                                    child: Padding(
                                                                                      padding: EdgeInsets.all(8.0),
                                                                                      child: Text(
                                                                                        '#${driverListItem.entryNumber?.toString()}',
                                                                                        style: FlutterFlowTheme.of(context).headlineSmall.override(
                                                                                              font: GoogleFonts.interTight(
                                                                                                fontWeight: FontWeight.bold,
                                                                                                fontStyle: FlutterFlowTheme.of(context).headlineSmall.fontStyle,
                                                                                              ),
                                                                                              color: Colors.white,
                                                                                              fontSize: 16.0,
                                                                                              letterSpacing: 0.0,
                                                                                              fontWeight: FontWeight.bold,
                                                                                              fontStyle: FlutterFlowTheme.of(context).headlineSmall.fontStyle,
                                                                                            ),
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                                ),
                                                                              ),
                                                                              Column(
                                                                                mainAxisSize: MainAxisSize.max,
                                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                                children: [
                                                                                  Container(
                                                                                    width: MediaQuery.sizeOf(context).width * 0.4,
                                                                                    decoration: BoxDecoration(),
                                                                                    child: Text(
                                                                                      cardDetails.driverName,
                                                                                          style: FlutterFlowTheme.of(context).titleMedium.override(
                                                                                                font: GoogleFonts.interTight(
                                                                                                  fontWeight: FontWeight.w500,
                                                                                                  fontStyle: FlutterFlowTheme.of(context).titleMedium.fontStyle,
                                                                                                ),
                                                                                                color: Colors.white,
                                                                                                fontSize: 14.0,
                                                                                                letterSpacing: 0.0,
                                                                                                fontWeight: FontWeight.w500,
                                                                                                fontStyle: FlutterFlowTheme.of(context).titleMedium.fontStyle,
                                                                                              ),
                                                                                          overflow: TextOverflow.ellipsis,
                                                                                    ),
                                                                                  ),
                                                                                  Text(
                                                                                    valueOrDefault<String>(
                                                                                      driverListItem.teamName,
                                                                                      '-',
                                                                                    ),
                                                                                    style: FlutterFlowTheme.of(context).bodySmall.override(
                                                                                          font: GoogleFonts.inter(
                                                                                            fontWeight: FontWeight.normal,
                                                                                            fontStyle: FlutterFlowTheme.of(context).bodySmall.fontStyle,
                                                                                          ),
                                                                                          color: Color(0xCCFFFFFF),
                                                                                          letterSpacing: 0.0,
                                                                                          fontWeight: FontWeight.normal,
                                                                                          fontStyle: FlutterFlowTheme.of(context).bodySmall.fontStyle,
                                                                                        ),
                                                                                  ),
                                                                                ],
                                                                              ),
                                                                            ].divide(SizedBox(width: 10.0)),
                                                                          ),
                                                                          Builder(
                                                                            builder:
                                                                                (context) {
                                                                              if ((driverListItem.driverOK ?? false) && (driverListItem.kartOK ?? false)) {
                                                                                return Padding(
                                                                                  padding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 2.0, 0.0),
                                                                                  child: Container(
                                                                                    width: 70.0,
                                                                                    height: 28.0,
                                                                                    decoration: BoxDecoration(
                                                                                      color: FlutterFlowTheme.of(context).success,
                                                                                      borderRadius: BorderRadius.circular(6.0),
                                                                                    ),
                                                                                    child: Align(
                                                                                      alignment: AlignmentDirectional(0.0, 0.0),
                                                                                      child: Text(
                                                                                        'OK',
                                                                                        textAlign: TextAlign.center,
                                                                                        style: FlutterFlowTheme.of(context).labelSmall.override(
                                                                                              font: GoogleFonts.inter(
                                                                                                fontWeight: FontWeight.w600,
                                                                                                fontStyle: FlutterFlowTheme.of(context).labelSmall.fontStyle,
                                                                                              ),
                                                                                              color: Colors.white,
                                                                                              letterSpacing: 0.0,
                                                                                              fontWeight: FontWeight.w600,
                                                                                              fontStyle: FlutterFlowTheme.of(context).labelSmall.fontStyle,
                                                                                            ),
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                                );
                                                                              } else {
                                                                                return Padding(
                                                                                  padding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 2.0, 0.0),
                                                                                  child: Container(
                                                                                    width: 70.0,
                                                                                    height: 28.0,
                                                                                    decoration: BoxDecoration(
                                                                                      color: Color(0xFFE67E22),
                                                                                      borderRadius: BorderRadius.circular(6.0),
                                                                                    ),
                                                                                    child: Align(
                                                                                      alignment: AlignmentDirectional(0.0, 0.0),
                                                                                      child: Text(
                                                                                        'Pending',
                                                                                        textAlign: TextAlign.center,
                                                                                        style: FlutterFlowTheme.of(context).labelSmall.override(
                                                                                              font: GoogleFonts.inter(
                                                                                                fontWeight: FontWeight.w600,
                                                                                                fontStyle: FlutterFlowTheme.of(context).labelSmall.fontStyle,
                                                                                              ),
                                                                                              color: Colors.white,
                                                                                              letterSpacing: 0.0,
                                                                                              fontWeight: FontWeight.w600,
                                                                                              fontStyle: FlutterFlowTheme.of(context).labelSmall.fontStyle,
                                                                                            ),
                                                                                      ),
                                                                                    ),
                                                                                  ),
                                                                                );
                                                                              }
                                                                            },
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            Padding(
                                                              padding:
                                                                  EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          10.0,
                                                                          5.0,
                                                                          10.0,
                                                                          0.0),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .max,
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .spaceBetween,
                                                                children: [
                                                                  Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .max,
                                                                    children: [
                                                                      Icon(
                                                                        Icons
                                                                            .category_outlined,
                                                                        color: FlutterFlowTheme.of(context)
                                                                            .accent1,
                                                                        size:
                                                                            16.0,
                                                                      ),
                                                                      Text(
                                                                        valueOrDefault<
                                                                            String>(
                                                                          driverListItem
                                                                              .category,
                                                                          '-',
                                                                        ),
                                                                        style: FlutterFlowTheme.of(context)
                                                                            .labelMedium
                                                                            .override(
                                                                              font: GoogleFonts.inter(
                                                                                fontWeight: FontWeight.w500,
                                                                                fontStyle: FlutterFlowTheme.of(context).labelMedium.fontStyle,
                                                                              ),
                                                                              color: FlutterFlowTheme.of(context).secondaryText,
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FontWeight.w500,
                                                                              fontStyle: FlutterFlowTheme.of(context).labelMedium.fontStyle,
                                                                            ),
                                                                      ),
                                                                    ].divide(SizedBox(
                                                                        width:
                                                                            6.0)),
                                                                  ),
                                                                  Row(
                                                                    mainAxisSize:
                                                                        MainAxisSize
                                                                            .max,
                                                                    children: [
                                                                      if (valueOrDefault<
                                                                          bool>(
                                                                        driverListItem
                                                                            .driverOK,
                                                                        false,
                                                                      ))
                                                                        Icon(
                                                                          Icons
                                                                              .sports_motorsports_outlined,
                                                                          color:
                                                                              FlutterFlowTheme.of(context).success,
                                                                          size:
                                                                              16.0,
                                                                        ),
                                                                      if (valueOrDefault<
                                                                          bool>(
                                                                        driverListItem
                                                                            .kartOK,
                                                                        false,
                                                                      ))
                                                                        Icon(
                                                                          Icons
                                                                              .directions_car_sharp,
                                                                          color:
                                                                              FlutterFlowTheme.of(context).success,
                                                                          size:
                                                                              16.0,
                                                                        ),
                                                                    ].divide(SizedBox(
                                                                        width:
                                                                            6.0)),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            Padding(
                                                              padding:
                                                                  EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          10.0,
                                                                          5.0,
                                                                          10.0,
                                                                          0.0),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .max,
                                                                children: [
                                                                  Expanded(
                                                                    child:
                                                                        FFButtonWidget(
                                                                      onPressed:
                                                                          () async {
                                                                        await _openDriverScrutiny(driverListItem);
                                                                      },
                                                                      text:
                                                                          'Driver Scrutiny',
                                                                      icon:
                                                                          Icon(
                                                                        Icons
                                                                            .person_outline_rounded,
                                                                        size:
                                                                            16.0,
                                                                      ),
                                                                      options:
                                                                          FFButtonOptions(
                                                                        height:
                                                                            35.0,
                                                                        padding: EdgeInsetsDirectional.fromSTEB(
                                                                            12.0,
                                                                            0.0,
                                                                            12.0,
                                                                            0.0),
                                                                        iconPadding: EdgeInsetsDirectional.fromSTEB(
                                                                            0.0,
                                                                            0.0,
                                                                            0.0,
                                                                            0.0),
                                                                        iconColor:
                                                                            FlutterFlowTheme.of(context).primary,
                                                                        color: Color(
                                                                            0x1A6C63FC),
                                                                        textStyle: FlutterFlowTheme.of(context)
                                                                            .labelMedium
                                                                            .override(
                                                                              font: GoogleFonts.inter(
                                                                                fontWeight: FontWeight.w600,
                                                                                fontStyle: FlutterFlowTheme.of(context).labelMedium.fontStyle,
                                                                              ),
                                                                              color: FlutterFlowTheme.of(context).secondaryText,
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FontWeight.w600,
                                                                              fontStyle: FlutterFlowTheme.of(context).labelMedium.fontStyle,
                                                                            ),
                                                                        elevation:
                                                                            10.0,
                                                                        borderSide:
                                                                            BorderSide(
                                                                          color:
                                                                              FlutterFlowTheme.of(context).success,
                                                                          width:
                                                                              1.0,
                                                                        ),
                                                                        borderRadius:
                                                                            BorderRadius.circular(10.0),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  Expanded(
                                                                    child:
                                                                        FFButtonWidget(
                                                                      onPressed:
                                                                          () async {
                                                                        await _openVehicleScrutiny(driverListItem);
                                                                      },
                                                                      text:
                                                                          'Vehicle Scrutiny',
                                                                      icon:
                                                                          Icon(
                                                                        Icons
                                                                            .directions_car_outlined,
                                                                        size:
                                                                            16.0,
                                                                      ),
                                                                      options:
                                                                          FFButtonOptions(
                                                                        height:
                                                                            35.0,
                                                                        padding: EdgeInsetsDirectional.fromSTEB(
                                                                            12.0,
                                                                            0.0,
                                                                            12.0,
                                                                            0.0),
                                                                        iconPadding: EdgeInsetsDirectional.fromSTEB(
                                                                            0.0,
                                                                            0.0,
                                                                            0.0,
                                                                            0.0),
                                                                        iconColor:
                                                                            Color(0xFFFF6B35),
                                                                        color: Color(
                                                                            0x1AFF6B35),
                                                                        textStyle: FlutterFlowTheme.of(context)
                                                                            .labelMedium
                                                                            .override(
                                                                              font: GoogleFonts.inter(
                                                                                fontWeight: FontWeight.w600,
                                                                                fontStyle: FlutterFlowTheme.of(context).labelMedium.fontStyle,
                                                                              ),
                                                                              color: Color(0xFFFF6B35),
                                                                              letterSpacing: 0.0,
                                                                              fontWeight: FontWeight.w600,
                                                                              fontStyle: FlutterFlowTheme.of(context).labelMedium.fontStyle,
                                                                            ),
                                                                        elevation:
                                                                            0.0,
                                                                        borderSide:
                                                                            BorderSide(
                                                                          color:
                                                                              Color(0xFFFF6B35),
                                                                          width:
                                                                              1.0,
                                                                        ),
                                                                        borderRadius:
                                                                            BorderRadius.circular(10.0),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ].divide(SizedBox(
                                                                    width:
                                                                        10.0)),
                                                              ),
                                                            ),
                                                            Padding(
                                                              padding:
                                                                  EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          0.0,
                                                                          5.0,
                                                                          0.0,
                                                                          0.0),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .max,
                                                                children: [
                                                                  Text(
                                                                    'Driver : ',
                                                                    style: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .override(
                                                                          font:
                                                                              GoogleFonts.inter(
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                          ),
                                                                          letterSpacing:
                                                                              0.0,
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                  ),
                                                                  Expanded(
                                                                    child:
                                                                        Container(
                                                                      width: MediaQuery.sizeOf(context)
                                                                              .width *
                                                                          0.7,
                                                                      decoration:
                                                                          BoxDecoration(),
                                                                      child: Text(
                                                                        cardDetails.driverRemarks,
                                                                            style: FlutterFlowTheme.of(context).bodyMedium.override(
                                                                                  font: GoogleFonts.inter(
                                                                                    fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                    fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                                  ),
                                                                                  fontSize: 12.0,
                                                                                  letterSpacing: 0.0,
                                                                                  fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                  fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                                ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            Divider(
                                                              thickness: 1.0,
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .alternate,
                                                            ),
                                                            Padding(
                                                              padding:
                                                                  EdgeInsetsDirectional
                                                                      .fromSTEB(
                                                                          0.0,
                                                                          5.0,
                                                                          0.0,
                                                                          0.0),
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .max,
                                                                children: [
                                                                  Text(
                                                                    'Vehicle : ',
                                                                    style: FlutterFlowTheme.of(
                                                                            context)
                                                                        .bodyMedium
                                                                        .override(
                                                                          font:
                                                                              GoogleFonts.inter(
                                                                            fontWeight:
                                                                                FontWeight.w600,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                          ),
                                                                          letterSpacing:
                                                                              0.0,
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                  ),
                                                                  Expanded(
                                                                    child:
                                                                        Container(
                                                                      width: MediaQuery.sizeOf(context)
                                                                              .width *
                                                                          0.7,
                                                                      decoration:
                                                                          BoxDecoration(),
                                                                      child: Text(
                                                                        cardDetails.vehicleRemarks,
                                                                            style: FlutterFlowTheme.of(context).bodyMedium.override(
                                                                                  font: GoogleFonts.inter(
                                                                                    fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                    fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                                  ),
                                                                                  fontSize: 12.0,
                                                                                  letterSpacing: 0.0,
                                                                                  fontWeight: FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                                                                                  fontStyle: FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                                                                                ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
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
                                                                    (FFMainAxisAlignment
                                                                            .spaceEvenly)
                                                                        .flutterValue,
                                                                crossAxisAlignment:
                                                                    (FFCrossAxisAlignment
                                                                            .end)
                                                                        .flutterValue,
                                                                textBaseline:
                                                                    TextBaseline
                                                                        .alphabetic,
                                                                children: [
                                                                  FFButtonWidget(
                                                                    onPressed:
                                                                        () async {
                                                                      await _runSheet(
                                                                        () => actions.generateScrutinySheetExcel(driverListItem.id!),
                                                                        (file) => _model.scruitnyexcel = file,
                                                                        "Couldn't create the Excel sheet. Please try again.",
                                                                      );
                                                                    },
                                                                    text:
                                                                        'Download Xls ',
                                                                    options:
                                                                        FFButtonOptions(
                                                                      height:
                                                                          20.0,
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
                                                                          .alternate,
                                                                      textStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .titleSmall
                                                                          .override(
                                                                            font:
                                                                                GoogleFonts.interTight(
                                                                              fontWeight: FlutterFlowTheme.of(context).titleSmall.fontWeight,
                                                                              fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                            ),
                                                                            color:
                                                                                FlutterFlowTheme.of(context).primaryText,
                                                                            letterSpacing:
                                                                                0.0,
                                                                            fontWeight:
                                                                                FlutterFlowTheme.of(context).titleSmall.fontWeight,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                          ),
                                                                      elevation:
                                                                          0.0,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              8.0),
                                                                    ),
                                                                  ),
                                                                  FFButtonWidget(
                                                                    onPressed:
                                                                        () async {
                                                                      await _runSheet(
                                                                        () => actions.generateScrutinySheetPdf(driverListItem.id!),
                                                                        (file) => _model.scrutinyPDF = file,
                                                                        "Couldn't create the PDF sheet. Please try again.",
                                                                      );
                                                                    },
                                                                    text:
                                                                        'Download PDF ',
                                                                    options:
                                                                        FFButtonOptions(
                                                                      height:
                                                                          20.0,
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
                                                                          .alternate,
                                                                      textStyle: FlutterFlowTheme.of(
                                                                              context)
                                                                          .titleSmall
                                                                          .override(
                                                                            font:
                                                                                GoogleFonts.interTight(
                                                                              fontWeight: FlutterFlowTheme.of(context).titleSmall.fontWeight,
                                                                              fontStyle: FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                            ),
                                                                            color:
                                                                                FlutterFlowTheme.of(context).primaryText,
                                                                            letterSpacing:
                                                                                0.0,
                                                                            fontWeight:
                                                                                FlutterFlowTheme.of(context).titleSmall.fontWeight,
                                                                            fontStyle:
                                                                                FlutterFlowTheme.of(context).titleSmall.fontStyle,
                                                                          ),
                                                                      elevation:
                                                                          0.0,
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                              8.0),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                        ].divide(SizedBox(height: 8.0)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional(0.0, 0.0),
                        child: Container(
                          width: 100.0,
                          height: 100.0,
                          decoration: BoxDecoration(),
                        ),
                      ),
                      Container(
                        width: 1.0,
                        height: 1.0,
                        child: custom_widgets.BackButtonOverrider(
                          width: 1.0,
                          height: 1.0,
                          onBack: () async {
                            context.goNamed(ScruitneerLandingWidget.routeName);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}
