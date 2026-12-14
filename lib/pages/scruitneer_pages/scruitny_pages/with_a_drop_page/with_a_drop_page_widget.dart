import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_message.dart';
import '/components/pull_to_refresh.dart';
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
import '/pages/user_pages/unsaved_changes.dart' show hasPageBelow;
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
  /// same parameters as before (one-make 4W now also gets driverScrutinyID); unknown or empty type → message, no form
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
    final routeName = switch (form) {
      VehicleScrutinyForm.touring => TouringVehicleScrutinyWidget.routeName,
      VehicleScrutinyForm.kart => KartScrutinycheckWidget.routeName,
      VehicleScrutinyForm.openWheel => OpenWheelVehicleScrutinyWidget.routeName,
      VehicleScrutinyForm.twoWheeler => TwoWheelerScrutinyWidget.routeName,
      VehicleScrutinyForm.onemake4w => Onemake4WScrutinyFormWidget.routeName,
    };
    // Same parameters as before, plus driverScrutinyID for the one-make 4W
    // form (V1, PG 8b): see vehicleScrutinyRouteParams.
    final params = vehicleScrutinyRouteParams(
      form,
      kartScrutinyID: kartScrutinyID,
      eventRegistrationID: eventRegistrationID,
      category: categoryParam,
      driverScrutinyID: driverScrutinyID,
      isTurboAllowed: isTurboAllowed,
    );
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

  /// Entry whose scrutiny sheet is being made (its menu shows a spinner).
  String? _sheetEntryId;

  /// Scrutiny sheet of one entry from the card's download menu (it used to
  /// be a full-width "Download Xls / Download PDF" row on every card).
  Future<void> _downloadSheet(
      EventRegistrationsRow entry, ScrutinySheetKind kind) async {
    final id = entry.id;
    if (id == null || _model.sheetBusy) {
      return;
    }
    safeSetState(() => _sheetEntryId = id);
    try {
      switch (kind) {
        case ScrutinySheetKind.pdf:
          await _runSheet(
            () => actions.generateScrutinySheetPdf(id),
            (file) => _model.scrutinyPDF = file,
            "Couldn't create the PDF sheet. Please try again.",
          );
        case ScrutinySheetKind.excel:
          await _runSheet(
            () => actions.generateScrutinySheetExcel(id),
            (file) => _model.scruitnyexcel = file,
            "Couldn't create the Excel sheet. Please try again.",
          );
      }
    } finally {
      if (mounted) {
        safeSetState(() => _sheetEntryId = null);
      }
    }
  }

  /// Download menu on the card header: PDF / Excel scrutiny sheet.
  Widget _sheetMenu(EventRegistrationsRow entry) {
    final theme = FlutterFlowTheme.of(context);
    if (_sheetEntryId == entry.id) {
      return SizedBox(
        width: 40.0,
        height: 40.0,
        child: Center(
          child: SizedBox(
            width: 18.0,
            height: 18.0,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              color: theme.info,
            ),
          ),
        ),
      );
    }
    Widget item(IconData icon, Color color, String label) => Row(
          children: [
            Icon(icon, color: color, size: 20.0),
            const SizedBox(width: 12.0),
            Text(label, style: theme.bodyMedium),
          ],
        );
    return SizedBox(
      width: 40.0,
      height: 40.0,
      child: PopupMenuButton<ScrutinySheetKind>(
        tooltip: kScrutinySheetMenuTooltip,
        padding: EdgeInsets.zero,
        color: theme.secondaryBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        icon: Icon(
          Icons.download_rounded,
          color: theme.info,
          size: 22.0,
        ),
        onSelected: (kind) => _downloadSheet(entry, kind),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: ScrutinySheetKind.pdf,
            child: item(Icons.picture_as_pdf_outlined, theme.error,
                kScrutinySheetPdfLabel),
          ),
          PopupMenuItem(
            value: ScrutinySheetKind.excel,
            child: item(Icons.table_chart_outlined, theme.success,
                kScrutinySheetExcelLabel),
          ),
        ],
      ),
    );
  }

  /// One compact filter dropdown (all three look the same).
  Widget _filterDropdown({
    required FormFieldController<String> controller,
    required List<String> options,
    required List<String> optionLabels,
    required String hint,
    required void Function(String?) onChanged,
  }) {
    final theme = FlutterFlowTheme.of(context);
    return FlutterFlowDropDown<String>(
      controller: controller,
      options: options,
      optionLabels: optionLabels,
      onChanged: onChanged,
      width: double.infinity,
      height: 44.0,
      textStyle: theme.bodyMedium.override(
        font: GoogleFonts.inter(
          fontWeight: theme.bodyMedium.fontWeight,
          fontStyle: theme.bodyMedium.fontStyle,
        ),
        fontSize: 13.0,
        letterSpacing: 0.0,
        fontWeight: theme.bodyMedium.fontWeight,
        fontStyle: theme.bodyMedium.fontStyle,
      ),
      hintText: hint,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: theme.secondaryText,
        size: 20.0,
      ),
      fillColor: theme.secondaryBackground,
      elevation: 2.0,
      borderColor: theme.alternate,
      borderWidth: 1.0,
      borderRadius: 8.0,
      margin: const EdgeInsetsDirectional.fromSTEB(8.0, 0.0, 4.0, 0.0),
      hidesUnderline: true,
      isOverButton: false,
      isSearchable: false,
      isMultiSelect: false,
    );
  }

  /// The event's categories, loaded once (category filter).
  Future<List<EventCategoriesRow>> _categories() =>
      _model.categoriesFuture ??= EventCategoriesTable().queryRows(
        queryFn: (q) => q
            .eqOrNull(
              'event_id',
              widget.eventID,
            )
            .order('category_order', ascending: true),
      );

  /// Filters in one row, pinned above the list: Team (always shown, as
  /// before), Category, Status. Same filter values as
  /// before ('ALL' = no filter).
  Widget _filterBar(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      color: theme.secondaryBackground,
      padding: const EdgeInsets.fromLTRB(10.0, 8.0, 10.0, 8.0),
      child: FutureBuilder<List<ChampionshipTeamsRow>>(
        future: _model.teamsFuture ??= loadHubTeams(widget.champshipID),
        builder: (context, teamsSnapshot) {
          final teamNames = hubTeamNames(
              (teamsSnapshot.data ?? const []).map((e) => e.teamName));
          final teamOptions = functions.addAllToDropdown(teamNames, 'ALL')!;
          return FutureBuilder<List<EventCategoriesRow>>(
            future: _categories(),
            builder: (context, categoriesSnapshot) {
              final categoryOptions = functions.addAllToDropdown(
                  (categoriesSnapshot.data ?? const [])
                      .map((e) => e.categoryName)
                      .toList(),
                  'ALL')!;
              return Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _filterDropdown(
                      controller: _model.teamDropdownValueController ??=
                          FormFieldController<String>(
                        _model.teamDropdownValue ??= 'ALL',
                      ),
                      options: teamOptions,
                      optionLabels:
                          hubFilterLabels(teamOptions, kAllTeamsLabel),
                      hint: 'Team',
                      onChanged: (val) async {
                        safeSetState(() => _model.teamDropdownValue = val);
                        _model.psSelectedTeam = _model.teamDropdownValue;
                        safeSetState(() {});
                        if (_model.psSelectedTeam == 'ALL') {
                          _model.psSelectedTeam = null;
                          safeSetState(() {});
                        }
                      },
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: _filterDropdown(
                      controller: _model.categoryDropDownValueController ??=
                          FormFieldController<String>(
                        _model.categoryDropDownValue ??= 'ALL',
                      ),
                      options: categoryOptions,
                      optionLabels: hubFilterLabels(
                          categoryOptions, kAllCategoriesLabel),
                      hint: 'Category',
                      onChanged: (val) async {
                        safeSetState(
                            () => _model.categoryDropDownValue = val);
                        if (_model.categoryDropDownValue == 'ALL') {
                          _model.psCategory = null;
                          safeSetState(() {});
                        } else {
                          _model.psCategory = _model.categoryDropDownValue;
                          safeSetState(() {});
                        }
                      },
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: _filterDropdown(
                      controller: _model.statusDropdownValueController ??=
                          FormFieldController<String>(
                        _model.statusDropdownValue ??= 'ALL',
                      ),
                      options: List<String>.from(['ALL', 'TRUE', 'FALSE']),
                      optionLabels: [kAnyStatusLabel, 'OK', 'Pending'],
                      hint: 'Status',
                      onChanged: (val) async {
                        safeSetState(() => _model.statusDropdownValue = val);
                        if (_model.statusDropdownValue == 'ALL') {
                          _model.psSelectedStatus = null;
                          safeSetState(() {});
                        } else {
                          _model.psSelectedStatus =
                              _model.statusDropdownValue == 'TRUE'
                                  ? true
                                  : false;
                          safeSetState(() {});
                        }
                      },
                    ),
                  ),
                ].divide(const SizedBox(width: 8.0)),
              );
            },
          );
        },
      ),
    );
  }

  /// "41 entries" line at the top of the list.
  Widget _entryCount(BuildContext context, ScrutinyHubData? hubData) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4.0, 0.0, 4.0, 8.0),
      child: Text(
        hubData == null
            ? entryCountLabel(null)
            : entryCountLabel(hubData.entries.length),
        style: theme.labelMedium.override(
          font: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontStyle: theme.labelMedium.fontStyle,
          ),
          color: theme.secondaryText,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w600,
          fontStyle: theme.labelMedium.fontStyle,
        ),
      ),
    );
  }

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
        final driverList = hubData?.entries ?? <EventRegistrationsRow>[];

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
            body: Column(
              children: [
                // Filters stay on screen while the list scrolls.
                _filterBar(context),
                Container(
                  height: 1.0,
                  color: FlutterFlowTheme.of(context).alternate,
                ),
                Expanded(
                  // Pull down to reload (also with a mouse on web), H3.
                  child: PullToRefresh(
                    onRefresh: _refreshPage,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding:
                          const EdgeInsets.fromLTRB(10.0, 10.0, 10.0, 80.0),
                      itemCount: hubData == null ? 2 : driverList.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _entryCount(context, hubData);
                        }
                        if (hubData == null) {
                          return _listLoadError();
                        }
                        return _entryCard(
                            context, driverList[index - 1], hubData);
                      },
                    ),
                  ),
                ),
                SizedBox(
                  width: 1.0,
                  height: 1.0,
                  child: custom_widgets.BackButtonOverrider(
                    width: 1.0,
                    height: 1.0,
                    // Back / iOS swipe-back pops like the arrow; onBack runs
                    // only when there is no page below (opened by URL).
                    canPop: hasPageBelow(context),
                    onBack: () async {
                      context.goNamed(ScruitneerLandingWidget.routeName);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// One entry card: number, name, team, status, Driver / Vehicle Scrutiny
  /// buttons, remarks; the scrutiny sheet downloads are in the header menu.
  Widget _entryCard(
    BuildContext context,
    EventRegistrationsRow driverListItem,
    ScrutinyHubData hubData,
  ) {
    // Name + remarks, loaded with the list (H8).
    final cardDetails = hubData.detailsFor(driverListItem);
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
                                                                          Expanded(child: Row(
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
                                                                                  child: FittedBox( // number shrinks to fit at large zoom
                                                                                    fit: BoxFit.scaleDown,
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
                                                                              Expanded(child: Column(
                                                                                mainAxisSize: MainAxisSize.max,
                                                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                                                children: [
                                                                                  Container(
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
                                                                                    maxLines: 1,
                                                                                    overflow: TextOverflow.ellipsis,
                                                                                  ),
                                                                                ],
                                                                              )),
                                                                            ].divide(SizedBox(width: 10.0)),
                                                                          )),
                                                                          const SizedBox(width: 8.0),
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
                                                                                    // Badge keeps its size; text shrinks to fit at large zoom.
                                                                                    child: FittedBox(
                                                                                      fit: BoxFit.scaleDown,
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
                                                                                    // Badge keeps its size; text shrinks to fit at large zoom.
                                                                                    child: FittedBox(
                                                                                      fit: BoxFit.scaleDown,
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
                                                                          _sheetMenu(driverListItem),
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
                                                                  // Long category names end in "…"
                                                                  // instead of running off the card.
                                                                  Expanded(
                                                                   child: Row(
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
                                                                      Flexible(
                                                                       child: Text(
                                                                        valueOrDefault<
                                                                            String>(
                                                                          driverListItem
                                                                              .category,
                                                                          '-',
                                                                        ),
                                                                        maxLines: 1,
                                                                        overflow: TextOverflow.ellipsis,
                                                                        style:FlutterFlowTheme.of(context)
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
                                                                      ),
                                                                    ].divide(SizedBox(
                                                                        width:
                                                                            6.0)),
                                                                   ),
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
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  );
  }
}
