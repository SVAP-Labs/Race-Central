import 'dart:async';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import '/pages/scruitneer_pages/sealing_pages/components/signature_component/signature_component_widget.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import '/components/app_message.dart';
import '/pages/user_pages/unsaved_changes.dart';
import '/pages/user_pages/02_driver_scruitny_pages/driver_scrutiny_helpers.dart';
import 'package:styled_divider/styled_divider.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'adult_driver_scrutinycheck_model.dart';
export 'adult_driver_scrutinycheck_model.dart';

/// create a page called driver scrutiny checks with the following data
/// entries - class - dropdown, competitor name - textfield, competition
/// number - drop down, blood group - drop down, competitor birth date, helmet
/// standard - drop down, helmet serial number - text field, overalls standard
/// - drop down, overalls serial number - text field, gloves standard - drop
/// down, gloves serial number - text field, shoes standard - dropdown, shoes
/// serial number - text field, body protection standard - drop down, body
/// protection serial number - text field
class AdultDriverScrutinycheckWidget extends StatefulWidget {
  const AdultDriverScrutinycheckWidget({
    super.key,
    required this.driverScrutinyID,
    required this.eventRegID,
    required this.pCategory,
  });

  final String? driverScrutinyID;
  final String? eventRegID;
  final String? pCategory;

  static String routeName = 'adult_driverScrutinycheck';
  static String routePath = '/jk-driver-scrutiny-check';

  @override
  State<AdultDriverScrutinycheckWidget> createState() =>
      _AdultDriverScrutinycheckWidgetState();
}

class _AdultDriverScrutinycheckWidgetState
    extends State<AdultDriverScrutinycheckWidget> with UnsavedChangesMixin {
  late AdultDriverScrutinycheckModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  /// Both ids are set, so the form may load and save (DS9). `eqOrNull('id',
  /// null)` drops the filter: never query or update without them.
  bool get _idsOk => driverScrutinyIdsOk(
        driverScrutinyId: widget.driverScrutinyID,
        eventRegistrationId: widget.eventRegID,
      );

  // Futures are cached here instead of being created in build() (every
  // rebuild re-ran each query, DS5); the rows are reloaded after a save.
  Future<List<DriverScrutinyRow>>? _driverRowFuture;
  List<DriverScrutinyRow>? _lastDriverRows;
  Future<List<EventRegistrationsRow>>? _registrationFuture;
  String? _registrationKey;
  Future<List<AppUsersRow>>? _appUserFuture;
  String? _appUserKey;

  /// Single-flight guard shared by the save buttons (DS1).
  bool _saving = false;

  // Form feedback (2026-12-08): tick on "Save Draft" / "Save Approvals"
  // success; scroll + shake on refusals (display only, never changes data).
  final _draftTick = AppSuccessTick();
  final _approvalsTick = AppSuccessTick();
  final _helmetStandardKey = GlobalKey<AppShakeTargetState>();
  final _helmetSerialKey = GlobalKey<AppShakeTargetState>();
  final _fhrStandardKey = GlobalKey<AppShakeTargetState>();
  final _fhrSerialKey = GlobalKey<AppShakeTargetState>();
  final _overallsStandardKey = GlobalKey<AppShakeTargetState>();
  final _overallsSerialKey = GlobalKey<AppShakeTargetState>();
  final _balaclavaStandardKey = GlobalKey<AppShakeTargetState>();
  final _undergarmentsStandardKey = GlobalKey<AppShakeTargetState>();
  final _glovesStandardKey = GlobalKey<AppShakeTargetState>();
  final _shoesStandardKey = GlobalKey<AppShakeTargetState>();
  final _socksStandardKey = GlobalKey<AppShakeTargetState>();
  final _driverSignatureKey = GlobalKey<AppShakeTargetState>();

  /// Submit refused: scroll to and shake the first field the Submit checks
  /// failed on (serial validators re-run on the current text, then unset
  /// standards), in form order.
  void _revealSubmitProblems() {
    bool fails(String? Function(BuildContext, String?)? validator,
            TextEditingController? controller) =>
        validator?.call(context, controller?.text) != null;
    final problems = <GlobalKey<AppShakeTargetState>, bool>{
      _helmetStandardKey: _model.helmetStandardValue == null,
      _helmetSerialKey: fails(_model.helmetSerialNumberTextControllerValidator,
          _model.helmetSerialNumberTextController),
      _fhrStandardKey: _model.fhrStandardValue == null,
      _fhrSerialKey: fails(_model.fhrSerialNumberTextControllerValidator,
          _model.fhrSerialNumberTextController),
      _overallsStandardKey: _model.overallProtStandardValue == null,
      _overallsSerialKey: fails(
          _model.overallProtSerialNumberTextControllerValidator,
          _model.overallProtSerialNumberTextController),
      _balaclavaStandardKey: _model.balaclavaStandardValue == null,
      _undergarmentsStandardKey: _model.undergarmentsStandardValue == null,
      _glovesStandardKey: _model.glovesStandardValue == null,
      _shoesStandardKey: _model.shoesStandardValue == null,
      _socksStandardKey: _model.socksStandardValue == null,
    };
    unawaited(revealProblems(problems.keys.toList(),
        hasProblem: (key) => problems[key]!));
  }

  /// Duplicate gear serials (scrutineer save refused): shake the serial
  /// fields the message names; when none can be determined, all three gear
  /// serial fields (first one scrolled into view).
  void _revealDuplicateGear(String message) {
    final serialKeys = [_helmetSerialKey, _fhrSerialKey, _overallsSerialKey];
    final hits = duplicateGearSerialIndexes(message, [
      _model.helmetSerialNumberTextController?.text,
      _model.fhrSerialNumberTextController?.text,
      _model.overallProtSerialNumberTextController?.text,
    ]);
    final targets =
        hits.isEmpty ? serialKeys : [for (final i in hits) serialKeys[i]];
    unawaited(revealFirstProblem(targets.first, alsoShake: targets.skip(1)));
  }

  /// The driver scrutiny row. A reload that comes back empty (network
  /// error) keeps the row shown before instead of the "not found" page.
  Future<List<DriverScrutinyRow>> _driverScrutinyRows() =>
      _driverRowFuture ??= DriverScrutinyTable()
          .querySingleRow(
            queryFn: (q) => q.eqOrNull('id', widget.driverScrutinyID),
          )
          .then((rows) {
        if (rows.isEmpty && _lastDriverRows != null) {
          return _lastDriverRows!;
        }
        _lastDriverRows = rows;
        return rows;
      });

  /// The entry's registration (by the row's registration id); no id → no
  /// query.
  Future<List<EventRegistrationsRow>> _registration(String? registrationId) {
    if (_registrationFuture == null || _registrationKey != registrationId) {
      _registrationKey = registrationId;
      _registrationFuture = hasMatchId(registrationId)
          ? EventRegistrationsTable().querySingleRow(
              queryFn: (q) => q.eqOrNull('id', registrationId),
            )
          : Future.value(const <EventRegistrationsRow>[]);
    }
    return _registrationFuture!;
  }

  /// The entry's driver (`app_users`), cached per driver id; no id → no
  /// query.
  Future<List<AppUsersRow>> _appUser(String? driverId) {
    if (_appUserFuture == null || _appUserKey != driverId) {
      _appUserKey = driverId;
      _appUserFuture = hasMatchId(driverId)
          ? AppUsersTable().querySingleRow(
              queryFn: (q) => q.eqOrNull('id', driverId),
            )
          : Future.value(const <AppUsersRow>[]);
    }
    return _appUserFuture!;
  }

  /// After a save: reload the scrutiny row and the registration (the old
  /// rebuild re-queried them), keeping the shown data until they arrive.
  void _reloadRows() {
    markSaved();
    safeSetState(() {
      _driverRowFuture = null;
      _registrationFuture = null;
    });
  }

  /// Starts a save: false when another save is running or an id is missing
  /// (then a message is shown and nothing is written).
  bool _beginSave(BuildContext context) {
    if (_saving) {
      return false;
    }
    if (!_idsOk) {
      showAppMessage(context, kDriverScrutinyMissingIdsMessage);
      return false;
    }
    _saving = true;
    markSaveStarted();
    return true;
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => AdultDriverScrutinycheckModel());

    _model.helmetSerialNumberFocusNode ??= FocusNode();

    _model.fhrSerialNumberFocusNode ??= FocusNode();

    _model.overallProtSerialNumberFocusNode ??= FocusNode();

    _model.scrutineerNameFocusNode ??= FocusNode();

    _model.textFieldFocusNode ??= FocusNode();

    _model.remarksTextFieldFocusNode ??= FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _draftTick.dispose();
    _approvalsTick.dispose();
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    if (!_idsOk) {
      return ScrutinyMessagePage(
        title: kDriverScrutinyTitle,
        message: kDriverScrutinyMissingIdsMessage,
        onBack: () => context.safePop(),
      );
    }

    return FutureBuilder<List<DriverScrutinyRow>>(
      future: _driverScrutinyRows(),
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
        List<DriverScrutinyRow> adultDriverScrutinycheckDriverScrutinyRowList =
            snapshot.data!;
        // DS4/DS9: no row, or no registration link → message, no form.
        if (adultDriverScrutinycheckDriverScrutinyRowList.isEmpty ||
            !hasMatchId(adultDriverScrutinycheckDriverScrutinyRowList.first.registrationId)) {
          return ScrutinyMessagePage(
            title: kDriverScrutinyTitle,
            message: kDriverScrutinyRowMissingMessage,
            onBack: () => context.safePop(),
          );
        }

        final adultDriverScrutinycheckDriverScrutinyRow =
            adultDriverScrutinycheckDriverScrutinyRowList.isNotEmpty
                ? adultDriverScrutinycheckDriverScrutinyRowList.first
                : null;
        // DS12: seed "Scrutiny OK" from the saved row when it loads.
        _model.workSwitchListTileValue = seedScrutinyOk(
            _model.workSwitchListTileValue, adultDriverScrutinycheckDriverScrutinyRow?.passed);
        // C4: once the scrutineer has approved the row (as loaded),
        // the driver can no longer change the form; the scrutineer can.
        final driverLocked = scrutinyLockedForDriver(
          isScrutineer: currentUserDocument?.role == UserRole.Scruitneer,
          savedPassed: adultDriverScrutinycheckDriverScrutinyRow?.passed,
        );
        nothingToSave = scrutinyNothingToSave(
          isScrutineer: currentUserDocument?.role == UserRole.Scruitneer,
          isSubmited: adultDriverScrutinycheckDriverScrutinyRow?.isSubmited,
          locked: driverLocked,
        );

        return UnsavedSwipeGuard(
          enabled: hasUnsavedChanges && hasPageBelow(context),
          onSwipe: leavePage,
          child: GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            appBar: AppBar(
              backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
              automaticallyImplyLeading: false,
              leading: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(8.0, 0.0, 8.0, 0.0),
                child: FlutterFlowIconButton(
                  borderRadius: 22.0,
                  buttonSize: 44.0,
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: FlutterFlowTheme.of(context).primaryText,
                    size: 24.0,
                  ),
                  onPressed: () async {
                    await leavePage();
                  },
                ),
              ),
              title: Text(
                'Driver Scrutiny Checks',
                style: FlutterFlowTheme.of(context).titleLarge.override(
                      font: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontStyle:
                            FlutterFlowTheme.of(context).titleLarge.fontStyle,
                      ),
                      color: FlutterFlowTheme.of(context).primaryText,
                      fontSize: 20.0,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.bold,
                      fontStyle:
                          FlutterFlowTheme.of(context).titleLarge.fontStyle,
                    ),
              ),
              actions: [],
              centerTitle: false,
              elevation: 10.0,
            ),
            body: Form(
              key: _model.formKey,
              autovalidateMode: AutovalidateMode.disabled,
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
                child: SingleChildScrollView(
                  child: ScrutinyFormWidthCap(
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      FutureBuilder<List<EventRegistrationsRow>>(
                        future: _registration(adultDriverScrutinycheckDriverScrutinyRow?.registrationId),
                        builder: (context, snapshot) {
                          // Customize what your widget looks like when it's loading.
                          if (!snapshot.hasData) {
                            return Center(
                              child: SizedBox(
                                width: 40.0,
                                height: 40.0,
                                child: SpinKitWave(
                                  color: FlutterFlowTheme.of(context).primary,
                                  size: 40.0,
                                ),
                              ),
                            );
                          }
                          List<EventRegistrationsRow>
                              containerEventRegistrationsRowList =
                              snapshot.data!;

                          final containerEventRegistrationsRow =
                              containerEventRegistrationsRowList.isNotEmpty
                                  ? containerEventRegistrationsRowList.first
                                  : null;

                          return Container(
                            width: scrutinyFormWidth(context) * 1.0,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .secondaryBackground,
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(
                                color: FlutterFlowTheme.of(context).alternate,
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                  0.0, 10.0, 0.0, 10.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  FutureBuilder<List<AppUsersRow>>(
                                    future: _appUser(containerEventRegistrationsRow?.driverId),
                                    builder: (context, snapshot) {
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
                                      List<AppUsersRow>
                                          containerAppUsersRowList =
                                          snapshot.data!;

                                      final containerAppUsersRow =
                                          containerAppUsersRowList.isNotEmpty
                                              ? containerAppUsersRowList.first
                                              : null;

                                      return Container(
                                        width:
                                            scrutinyFormWidth(context) *
                                                1.0,
                                        decoration: BoxDecoration(),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          crossAxisAlignment:
                                              (FFCrossAxisAlignment.stretch)
                                                  .flutterValue,
                                          textBaseline: TextBaseline.alphabetic,
                                          children: [
                                            Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      0.0, 10.0, 0.0, 10.0),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                mainAxisAlignment:
                                                    (FFMainAxisAlignment
                                                            .spaceBetween)
                                                        .flutterValue,
                                                children: [
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(10.0, 0.0,
                                                                0.0, 0.0),
                                                    child: Text(
                                                      'COMPETITION NUMBER',
                                                      style: FlutterFlowTheme
                                                              .of(context)
                                                          .labelMedium
                                                          .override(
                                                            font: GoogleFonts
                                                                .inter(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontStyle:
                                                                  FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelMedium
                                                                      .fontStyle,
                                                            ),
                                                            color: FlutterFlowTheme
                                                                    .of(context)
                                                                .primaryText,
                                                            fontSize: 14.0,
                                                            letterSpacing: 1.0,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 0.0,
                                                                10.0, 0.0),
                                                    child: Text(
                                                      containerEventRegistrationsRow?.entryNumber?.toString() ?? '-',
                                                      style:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .override(
                                                                font:
                                                                    GoogleFonts
                                                                        .inter(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .normal,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .fontStyle,
                                                                ),
                                                                color: FlutterFlowTheme.of(
                                                                        context)
                                                                    .error,
                                                                fontSize: 18.0,
                                                                letterSpacing:
                                                                    0.0,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .normal,
                                                                fontStyle: FlutterFlowTheme.of(
                                                                        context)
                                                                    .bodyMedium
                                                                    .fontStyle,
                                                              ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            StyledDivider(
                                              thickness: 1.0,
                                              indent: 50.0,
                                              endIndent: 50.0,
                                              color:
                                                  FlutterFlowTheme.of(context)
                                                      .alternate,
                                              lineStyle:
                                                  DividerLineStyle.dashed,
                                            ),
                                            Column(
                                              mainAxisSize: MainAxisSize.max,
                                              crossAxisAlignment:
                                                  (FFCrossAxisAlignment.center)
                                                      .flutterValue,
                                              textBaseline:
                                                  TextBaseline.alphabetic,
                                              children: [
                                                Padding(
                                                  padding: EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          10.0, 0.0, 0.0, 0.0),
                                                  child: Text(
                                                    'COMPETITOR NAME',
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .labelMedium
                                                        .override(
                                                          font:
                                                              GoogleFonts.inter(
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .primaryText,
                                                          fontSize: 14.0,
                                                          letterSpacing: 1.0,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .labelMedium
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                ),
                                                Align(
                                                  alignment:
                                                      AlignmentDirectional(
                                                          0.0, 0.0),
                                                  child: Padding(
                                                    padding:
                                                        EdgeInsetsDirectional
                                                            .fromSTEB(10.0, 0.0,
                                                                0.0, 0.0),
                                                    child: Text(
                                                      valueOrDefault<String>(
                                                        containerAppUsersRow
                                                            ?.name,
                                                        '-',
                                                      ),
                                                      style: FlutterFlowTheme
                                                              .of(context)
                                                          .labelMedium
                                                          .override(
                                                            font: GoogleFonts
                                                                .inter(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontStyle:
                                                                  FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelMedium
                                                                      .fontStyle,
                                                            ),
                                                            color: FlutterFlowTheme
                                                                    .of(context)
                                                                .tertiary,
                                                            fontSize: 14.0,
                                                            letterSpacing: 1.0,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .labelMedium
                                                                    .fontStyle,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ].divide(SizedBox(height: 6.0)),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  StyledDivider(
                                    height: 8.0,
                                    thickness: 1.0,
                                    indent: 50.0,
                                    endIndent: 50.0,
                                    color: FlutterFlowTheme.of(context).alternate,
                                    lineStyle: DividerLineStyle.dashed,
                                  ),
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        0.0, 10.0, 10.0, 0.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  10.0, 0.0, 0.0, 0.0),
                                          child: Text(
                                            'CATEGORY',
                                            style: FlutterFlowTheme.of(context)
                                                .labelMedium
                                                .override(
                                                  font: GoogleFonts.inter(
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .labelMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .primaryText,
                                                  fontSize: 14.0,
                                                  letterSpacing: 1.0,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ),
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  10.0, 0.0, 0.0, 0.0),
                                          child: Text(
                                            valueOrDefault<String>(
                                              containerEventRegistrationsRow
                                                  ?.category,
                                              '-',
                                            ),
                                            style: FlutterFlowTheme.of(context)
                                                .labelMedium
                                                .override(
                                                  font: GoogleFonts.inter(
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .labelMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .tertiary,
                                                  fontSize: 16.0,
                                                  letterSpacing: 1.0,
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      Padding(
                        padding:
                            EdgeInsetsDirectional.fromSTEB(0.0, 4.0, 0.0, 0.0),
                        child: Text(
                          'Driver Safety Equipment',
                          style:
                              FlutterFlowTheme.of(context).titleMedium.override(
                                    font: GoogleFonts.inter(
                                      fontWeight: FontWeight.bold,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleMedium
                                          .fontStyle,
                                    ),
                                    color: FlutterFlowTheme.of(context).primaryText,
                                    fontSize: 16.0,
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.bold,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleMedium
                                        .fontStyle,
                                  ),
                        ),
                      ),
                      if (currentUserDocument?.role == UserRole.Scruitneer)
                        AuthUserStreamWidget(
                          builder: (context) => Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: ScrutinyCheckAllButton(
                              // C2b: ticks every check item on screen; saved only by
                              // the scrutineer's Save.
                              onPressed: () => editState(() {
                                _model.helmetCheckboxValue = true;
                                _model.overallsCheckboxValue = true;
                                _model.glovesCheckboxValue = true;
                                _model.shoesCheckboxValue = true;
                                _model.fhrbodyProtectCheckboxValue = true;
                              }),
                            ),
                          ),
                        ),
                      Container(
                        width: scrutinyFormWidth(context) * 1.0,
                        decoration: BoxDecoration(
                          color:
                              FlutterFlowTheme.of(context).secondaryBackground,
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(
                            color: FlutterFlowTheme.of(context).alternate,
                            width: 1.0,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment:
                                (FFMainAxisAlignment.start).flutterValue,
                            crossAxisAlignment:
                                (FFCrossAxisAlignment.start).flutterValue,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'Safety Equipment',
                                style: FlutterFlowTheme.of(context)
                                    .titleSmall
                                    .override(
                                      color: FlutterFlowTheme.of(context)
                                          .primaryText,
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .titleSmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleSmall
                                          .fontStyle,
                                    ),
                              ),
                              FutureBuilder<List<EventRegistrationsRow>>(
                                future: _registration(adultDriverScrutinycheckDriverScrutinyRow?.registrationId),
                                builder: (context, snapshot) {
                                  // Customize what your widget looks like when it's loading.
                                  if (!snapshot.hasData) {
                                    return Center(
                                      child: SizedBox(
                                        width: 40.0,
                                        height: 40.0,
                                        child: SpinKitWave(
                                          color: FlutterFlowTheme.of(context)
                                              .primary,
                                          size: 40.0,
                                        ),
                                      ),
                                    );
                                  }

                                  return Column(
                                    mainAxisSize: MainAxisSize.max,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.max,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Padding(
                                            padding:
                                                EdgeInsetsDirectional.fromSTEB(
                                                    10.0, 0.0, 0.0, 0.0),
                                            child: Text(
                                              'HELMET STANDARD',
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .labelMedium
                                                  .override(
                                                    font: GoogleFonts.inter(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelMedium
                                                              .fontStyle,
                                                    ),
                                                    color: FlutterFlowTheme.of(
                                                            context)
                                                        .primaryText,
                                                    fontSize: 14.0,
                                                    letterSpacing: 1.0,
                                                    fontWeight: FontWeight.w600,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .labelMedium
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ),
                                          if (currentUserDocument?.role ==
                                              UserRole.Scruitneer)
                                            Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(0.0, 0.0, 5.0, 0.0),
                                              child: AuthUserStreamWidget(
                                                builder: (context) => Theme(
                                                  data: ThemeData(
                                                    checkboxTheme:
                                                        CheckboxThemeData(
                                                      visualDensity: VisualDensity.standard,
                                                      materialTapTargetSize: MaterialTapTargetSize.padded,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4.0),
                                                      ),
                                                    ),
                                                    unselectedWidgetColor:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .accent2,
                                                  ),
                                                  child: Checkbox(
                                                    value: _model
                                                            .helmetCheckboxValue ??=
                                                        adultDriverScrutinycheckDriverScrutinyRow?.isHelmetChecked ?? false,
                                                    onChanged:
                                                        (newValue) async {
                                                      editState(() => _model
                                                              .helmetCheckboxValue =
                                                          newValue!);
                                                    },
                                                    side: BorderSide(
                                                                width: 2,
                                                                color: FlutterFlowTheme.of(
                                                                        context)
                                                                    .accent2,
                                                              ),
                                                    activeColor:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .primary,
                                                    checkColor:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .secondaryText,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(0.0),
                                        child: Image.asset(
                                          'assets/images/Helmet_standard.jpg',
                                          width:
                                              scrutinyFormWidth(context) *
                                                  1.0,
                                          height: 80.0,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                      AppShakeTarget(key: _helmetStandardKey, child: FlutterFlowDropDown<String>(
                                        controller: _model
                                                .helmetStandardValueController ??=
                                            FormFieldController<String>(
                                          _model.helmetStandardValue ??=
                                              adultDriverScrutinycheckDriverScrutinyRow
                                                  ?.helmetStandard,
                                        ),
                                        options: [
                                          'FIA 8860-2010',
                                          'FIA 8860-2018',
                                          'FIA 8860-2018 ABP',
                                          'FIA 8859-2024',
                                          'FIA 8859-2024 ABP',
                                          'FIA 8859-2015'
                                        ],
                                        onChanged: (val) => editState(() =>
                                            _model.helmetStandardValue = val),
                                        width: double.infinity,
                                        height: 40.0,
                                        textStyle: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .override(
                                              color: FlutterFlowTheme.of(context).primaryText,
                                              fontSize: 14.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.normal,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                        hintText: 'Select Helmet Standard',
                                        icon: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: FlutterFlowTheme.of(context).secondaryText,
                                          size: 24.0,
                                        ),
                                        fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                        elevation: 2.0,
                                        borderColor: FlutterFlowTheme.of(context).alternate,
                                        borderWidth: 1.0,
                                        borderRadius: 10.0,
                                        margin: EdgeInsets.all(10.0),
                                        hidesUnderline: true,
                                        disabled: driverLocked,
                                        isSearchable: false,
                                        isMultiSelect: false,
                                      )),
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            0.0, 5.0, 0.0, 0.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Padding(
                                              padding: EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      10.0, 0.0, 0.0, 0.0),
                                              child: Text(
                                                'HELMET SERIAL NUMBER',
                                                style: FlutterFlowTheme.of(
                                                        context)
                                                    .labelMedium
                                                    .override(
                                                      font: GoogleFonts.inter(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .labelMedium
                                                                .fontStyle,
                                                      ),
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primaryText,
                                                      fontSize: 14.0,
                                                      letterSpacing: 1.0,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelMedium
                                                              .fontStyle,
                                                    ),
                                              ),
                                            ),
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(0.0),
                                              child: Image.asset(
                                                'assets/images/Helmet_Sr_No.jpg',
                                                width:
                                                    scrutinyFormWidth(context) *
                                                        1.0,
                                                height: 80.0,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                            AppShakeTarget(key: _helmetSerialKey, child: Container(
                                              width: scrutinyFormWidth(context) *
                                                  1.0,
                                              child: TextFormField(
                                                readOnly: driverLocked,
                                                controller: _model
                                                        .helmetSerialNumberTextController ??=
                                                    TextEditingController(
                                                  text:
                                                      adultDriverScrutinycheckDriverScrutinyRow
                                                          ?.helmetSerialNumber,
                                                ),
                                                focusNode: _model
                                                    .helmetSerialNumberFocusNode,
                                                onChanged: (_) {
                                                  markEdited();
                                                  EasyDebounce.debounce(
                                                  '_model.helmetSerialNumberTextController',
                                                  Duration(milliseconds: 2000),
                                                  () => safeSetState(() {}),
                                                );
                                                },
                                                autofocus: false,
                                                textInputAction:
                                                    TextInputAction.next,
                                                obscureText: false,
                                                decoration: InputDecoration(
                                                  hintText:
                                                      'Enter helmet serial number',
                                                  hintStyle: FlutterFlowTheme
                                                          .of(context)
                                                      .bodyMedium
                                                      .override(
                                                        color:
                                                            FlutterFlowTheme.of(context).secondaryText,
                                                        fontSize: 14.0,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FontWeight.normal,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: FlutterFlowTheme.of(context).alternate,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10.0),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: FlutterFlowTheme.of(context).tertiary,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10.0),
                                                  ),
                                                  errorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: FlutterFlowTheme.of(context).error,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10.0),
                                                  ),
                                                  focusedErrorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: FlutterFlowTheme.of(context).error,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10.0),
                                                  ),
                                                  filled: true,
                                                  fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                                  suffixIcon: !driverLocked && _model
                                                          .helmetSerialNumberTextController!
                                                          .text
                                                          .isNotEmpty
                                                      ? InkWell(
                                                          onTap: () async {
                                                            _model
                                                                .helmetSerialNumberTextController
                                                                ?.clear();
                                                            editState(() {});
                                                          },
                                                          child: Icon(
                                                            Icons.clear,
                                                            color: FlutterFlowTheme.of(context).secondaryText,
                                                            size: 22.0,
                                                          ),
                                                        )
                                                      : null,
                                                ),
                                                style: FlutterFlowTheme.of(
                                                        context)
                                                    .bodyMedium
                                                    .override(
                                                      color: FlutterFlowTheme.of(context).primaryText,
                                                      fontSize: 14.0,
                                                      letterSpacing: 0.0,
                                                      fontWeight:
                                                          FontWeight.normal,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                                validator: _model
                                                    .helmetSerialNumberTextControllerValidator
                                                    .asValidator(context),
                                              ),
                                            )),
                                          ].divide(SizedBox(height: 6.0)),
                                        ),
                                      ),
                                    ].divide(SizedBox(height: 6.0)),
                                  );
                                },
                              ),
                              StyledDivider(
                                thickness: 2.0,
                                indent: 50.0,
                                endIndent: 50.0,
                                color: FlutterFlowTheme.of(context).alternate,
                                lineStyle: DividerLineStyle.dashed,
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment:
                                    (FFMainAxisAlignment.start).flutterValue,
                                crossAxisAlignment:
                                    (FFCrossAxisAlignment.start).flutterValue,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment:
                                        (FFMainAxisAlignment.spaceBetween)
                                            .flutterValue,
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            10.0, 0.0, 0.0, 0.0),
                                        child: Text(
                                          'FHR STANDARD',
                                          style: FlutterFlowTheme.of(context)
                                              .labelMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                fontSize: 14.0,
                                                letterSpacing: 1.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                      if (currentUserDocument?.role ==
                                          UserRole.Scruitneer)
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 5.0, 0.0),
                                          child: AuthUserStreamWidget(
                                            builder: (context) => Theme(
                                              data: ThemeData(
                                                checkboxTheme:
                                                    CheckboxThemeData(
                                                  visualDensity: VisualDensity.standard,
                                                  materialTapTargetSize: MaterialTapTargetSize.padded,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4.0),
                                                  ),
                                                ),
                                                unselectedWidgetColor:
                                                    FlutterFlowTheme.of(context)
                                                        .accent2,
                                              ),
                                              child: Checkbox(
                                                value: _model
                                                        .fhrbodyProtectCheckboxValue ??=
                                                    adultDriverScrutinycheckDriverScrutinyRow?.isBodyProtChecked ?? false,
                                                onChanged: (newValue) async {
                                                  editState(() => _model
                                                          .fhrbodyProtectCheckboxValue =
                                                      newValue!);
                                                },
                                                side: BorderSide(
                                                        width: 2,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .accent2,
                                                      ),
                                                activeColor:
                                                    FlutterFlowTheme.of(context)
                                                        .primary,
                                                checkColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryText,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(0.0),
                                    child: Image.asset(
                                      'assets/images/FHR_Standard.png',
                                      width: scrutinyFormWidth(context) *
                                          0.833,
                                      height: 80.0,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  AppShakeTarget(key: _fhrStandardKey, child: FlutterFlowDropDown<String>(
                                    controller:
                                        _model.fhrStandardValueController ??=
                                            FormFieldController<String>(
                                      _model.fhrStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.bodyProtectionStandard,
                                    ),
                                    options: ['FIA 8858-2002', 'FIA 8858-2010'],
                                    onChanged: (val) => editState(
                                        () => _model.fhrStandardValue = val),
                                    width: double.infinity,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText: 'Select FHR Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    isOverButton: false,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        10.0, 0.0, 0.0, 0.0),
                                    child: Text(
                                      'FHR SERIAL NUMBER',
                                      style: FlutterFlowTheme.of(context)
                                          .labelMedium
                                          .override(
                                            font: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelMedium
                                                      .fontStyle,
                                            ),
                                            color: FlutterFlowTheme.of(context)
                                                .primaryText,
                                            fontSize: 14.0,
                                            letterSpacing: 1.0,
                                            fontWeight: FontWeight.w600,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelMedium
                                                    .fontStyle,
                                          ),
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(0.0),
                                    child: Image.asset(
                                      'assets/images/FHR_Sr_No.png',
                                      width: scrutinyFormWidth(context) *
                                          0.833,
                                      height: 80.0,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  AppShakeTarget(key: _fhrSerialKey, child: Container(
                                    width: double.infinity,
                                    child: TextFormField(
                                      readOnly: driverLocked,
                                      controller: _model
                                              .fhrSerialNumberTextController ??=
                                          TextEditingController(
                                        text:
                                            adultDriverScrutinycheckDriverScrutinyRow
                                                ?.bodyProtectionSerialNumber,
                                      ),
                                      focusNode:
                                          _model.fhrSerialNumberFocusNode,
                                      onChanged: (_) {
                                        markEdited();
                                        EasyDebounce.debounce(
                                        '_model.fhrSerialNumberTextController',
                                        Duration(milliseconds: 2000),
                                        () => safeSetState(() {}),
                                      );
                                      },
                                      textInputAction: TextInputAction.next,
                                      obscureText: false,
                                      decoration: InputDecoration(
                                        hintText: 'Enter FHR serial number',
                                        hintStyle: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .override(
                                              color: FlutterFlowTheme.of(context).secondaryText,
                                              fontSize: 14.0,
                                              letterSpacing: 0.0,
                                              fontWeight: FontWeight.normal,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodyMedium
                                                      .fontStyle,
                                            ),
                                        enabledBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                            color: FlutterFlowTheme.of(context).alternate,
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10.0),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                            color: FlutterFlowTheme.of(context).tertiary,
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10.0),
                                        ),
                                        errorBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                            color: FlutterFlowTheme.of(context).error,
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10.0),
                                        ),
                                        focusedErrorBorder: OutlineInputBorder(
                                          borderSide: BorderSide(
                                            color: FlutterFlowTheme.of(context).error,
                                            width: 1.0,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10.0),
                                        ),
                                        filled: true,
                                        fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                        suffixIcon: !driverLocked && _model
                                                .fhrSerialNumberTextController!
                                                .text
                                                .isNotEmpty
                                            ? InkWell(
                                                onTap: () async {
                                                  _model
                                                      .fhrSerialNumberTextController
                                                      ?.clear();
                                                  editState(() {});
                                                },
                                                child: Icon(
                                                  Icons.clear,
                                                  size: 22,
                                                ),
                                              )
                                            : null,
                                      ),
                                      style: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            color: FlutterFlowTheme.of(context).primaryText,
                                            fontSize: 14.0,
                                            letterSpacing: 0.0,
                                            fontWeight: FontWeight.normal,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .fontStyle,
                                          ),
                                      validator: _model
                                          .fhrSerialNumberTextControllerValidator
                                          .asValidator(context),
                                    ),
                                  )),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                              StyledDivider(
                                thickness: 2.0,
                                indent: 50.0,
                                endIndent: 50.0,
                                color: FlutterFlowTheme.of(context).alternate,
                                lineStyle: DividerLineStyle.dashed,
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            5.0, 0.0, 0.0, 0.0),
                                        child: Text(
                                          'PROTECTIVE CLOTHING STANDARD',
                                          style: FlutterFlowTheme.of(context)
                                              .labelMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                fontSize: 14.0,
                                                letterSpacing: 1.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                      if (currentUserDocument?.role ==
                                          UserRole.Scruitneer)
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 5.0, 0.0),
                                          child: AuthUserStreamWidget(
                                            builder: (context) => Theme(
                                              data: ThemeData(
                                                checkboxTheme:
                                                    CheckboxThemeData(
                                                  visualDensity: VisualDensity.standard,
                                                  materialTapTargetSize: MaterialTapTargetSize.padded,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4.0),
                                                  ),
                                                ),
                                                unselectedWidgetColor:
                                                    FlutterFlowTheme.of(context)
                                                        .accent2,
                                              ),
                                              child: Checkbox(
                                                value: _model
                                                        .overallsCheckboxValue ??=
                                                    adultDriverScrutinycheckDriverScrutinyRow?.isOverallsChecked ?? false,
                                                onChanged: (newValue) async {
                                                  editState(() => _model
                                                          .overallsCheckboxValue =
                                                      newValue!);
                                                },
                                                side: BorderSide(
                                                        width: 2,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .accent2,
                                                      ),
                                                activeColor:
                                                    FlutterFlowTheme.of(context)
                                                        .primary,
                                                checkColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryText,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8.0),
                                    child: Image.asset(
                                      'assets/images/overalls_standard.jpg',
                                      width: 378.6,
                                      height: 144.43,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  AppShakeTarget(key: _overallsStandardKey, child: FlutterFlowDropDown<String>(
                                    controller: _model
                                            .overallProtStandardValueController ??=
                                        FormFieldController<String>(
                                      _model.overallProtStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.overallsStandard,
                                    ),
                                    options: ['FIA 8856-2000', 'FIA 8856-2018'],
                                    onChanged: (val) => editState(() =>
                                        _model.overallProtStandardValue = val),
                                    width:
                                        scrutinyFormWidth(context) * 1.0,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText:
                                        'Select Overalls Protection Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                  Column(
                                    mainAxisSize: MainAxisSize.max,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            5.0, 0.0, 0.0, 0.0),
                                        child: Text(
                                          'PROTECTIVE CLOTHING SERIAL NUMBER',
                                          style: FlutterFlowTheme.of(context)
                                              .labelMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                fontSize: 14.0,
                                                letterSpacing: 1.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                      Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8.0),
                                            child: Image.asset(
                                              'assets/images/overalls_Sr_no.png',
                                              width: 378.6,
                                              height: 95.5,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8.0),
                                            child: Image.asset(
                                              'assets/images/Overalls_Serial_Number.jpg',
                                              width: 200.0,
                                              height: 200.0,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ],
                                      ),
                                      AppShakeTarget(key: _overallsSerialKey, child: Container(
                                        width: double.infinity,
                                        child: TextFormField(
                                          readOnly: driverLocked,
                                          controller: _model
                                                  .overallProtSerialNumberTextController ??=
                                              TextEditingController(
                                            text:
                                                adultDriverScrutinycheckDriverScrutinyRow
                                                    ?.overallsSerialNumber,
                                          ),
                                          focusNode: _model
                                              .overallProtSerialNumberFocusNode,
                                          onChanged: (_) {
                                            markEdited();
                                            EasyDebounce.debounce(
                                            '_model.overallProtSerialNumberTextController',
                                            Duration(milliseconds: 2000),
                                            () => safeSetState(() {}),
                                          );
                                          },
                                          autofocus: false,
                                          textInputAction: TextInputAction.next,
                                          obscureText: false,
                                          decoration: InputDecoration(
                                            hintText:
                                                'Enter protective clothing serial number',
                                            hintStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodyMedium
                                                    .override(
                                                      color: FlutterFlowTheme.of(context).secondaryText,
                                                      fontSize: 14.0,
                                                      letterSpacing: 0.0,
                                                      fontWeight:
                                                          FontWeight.normal,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .bodyMedium
                                                              .fontStyle,
                                                    ),
                                            enabledBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: FlutterFlowTheme.of(context).alternate,
                                                width: 1.0,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10.0),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: FlutterFlowTheme.of(context).tertiary,
                                                width: 1.0,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10.0),
                                            ),
                                            errorBorder: OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: FlutterFlowTheme.of(context).error,
                                                width: 1.0,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10.0),
                                            ),
                                            focusedErrorBorder:
                                                OutlineInputBorder(
                                              borderSide: BorderSide(
                                                color: FlutterFlowTheme.of(context).error,
                                                width: 1.0,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10.0),
                                            ),
                                            filled: true,
                                            fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                            suffixIcon: !driverLocked && _model
                                                    .overallProtSerialNumberTextController!
                                                    .text
                                                    .isNotEmpty
                                                ? InkWell(
                                                    onTap: () async {
                                                      _model
                                                          .overallProtSerialNumberTextController
                                                          ?.clear();
                                                      editState(() {});
                                                    },
                                                    child: Icon(
                                                      Icons.clear,
                                                      color: FlutterFlowTheme.of(context).secondaryText,
                                                      size: 22.0,
                                                    ),
                                                  )
                                                : null,
                                          ),
                                          style: FlutterFlowTheme.of(context)
                                              .bodyMedium
                                              .override(
                                                color: FlutterFlowTheme.of(context).primaryText,
                                                fontSize: 14.0,
                                                letterSpacing: 0.0,
                                                fontWeight: FontWeight.normal,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .fontStyle,
                                              ),
                                          validator: _model
                                              .overallProtSerialNumberTextControllerValidator
                                              .asValidator(context),
                                        ),
                                      )),
                                    ].divide(SizedBox(height: 6.0)),
                                  ),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                            ].divide(SizedBox(height: 10.0)),
                          ),
                        ),
                      ),
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color:
                              FlutterFlowTheme.of(context).secondaryBackground,
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(
                            color: FlutterFlowTheme.of(context).alternate,
                            width: 1.0,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment:
                                (FFMainAxisAlignment.start).flutterValue,
                            crossAxisAlignment:
                                (FFCrossAxisAlignment.start).flutterValue,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                'Safety Gear',
                                style: FlutterFlowTheme.of(context)
                                    .titleSmall
                                    .override(
                                      color: FlutterFlowTheme.of(context)
                                          .primaryText,
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .titleSmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .titleSmall
                                          .fontStyle,
                                    ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment:
                                    (FFMainAxisAlignment.start).flutterValue,
                                crossAxisAlignment:
                                    (FFCrossAxisAlignment.start).flutterValue,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        10.0, 0.0, 0.0, 0.0),
                                    child: Text(
                                      'BALACLAVA STANDARD',
                                      style: FlutterFlowTheme.of(context)
                                          .labelMedium
                                          .override(
                                            font: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelMedium
                                                      .fontStyle,
                                            ),
                                            color: FlutterFlowTheme.of(context)
                                                .primaryText,
                                            fontSize: 14.0,
                                            letterSpacing: 1.0,
                                            fontWeight: FontWeight.w600,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelMedium
                                                    .fontStyle,
                                          ),
                                    ),
                                  ),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8.0),
                                    child: Image.asset(
                                      'assets/images/Undergarments_standard.png',
                                      width: 378.6,
                                      height: 95.5,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  AppShakeTarget(key: _balaclavaStandardKey, child: FlutterFlowDropDown<String>(
                                    controller: _model
                                            .balaclavaStandardValueController ??=
                                        FormFieldController<String>(
                                      _model.balaclavaStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.balaclavaStandard,
                                    ),
                                    options: ['FIA 8856-2000', 'FIA 8856-2018'],
                                    onChanged: (val) => editState(() =>
                                        _model.balaclavaStandardValue = val),
                                    width:
                                        scrutinyFormWidth(context) * 1.0,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText: 'Select Balaclava Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    isOverButton: false,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment:
                                    (FFMainAxisAlignment.start).flutterValue,
                                crossAxisAlignment:
                                    (FFCrossAxisAlignment.start).flutterValue,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        10.0, 0.0, 0.0, 0.0),
                                    child: Text(
                                      'UNDERGARMENTS STANDARD',
                                      style: FlutterFlowTheme.of(context)
                                          .labelMedium
                                          .override(
                                            font: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelMedium
                                                      .fontStyle,
                                            ),
                                            color: FlutterFlowTheme.of(context)
                                                .primaryText,
                                            fontSize: 14.0,
                                            letterSpacing: 1.0,
                                            fontWeight: FontWeight.w600,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelMedium
                                                    .fontStyle,
                                          ),
                                    ),
                                  ),
                                  AppShakeTarget(key: _undergarmentsStandardKey, child: FlutterFlowDropDown<String>(
                                    controller: _model
                                            .undergarmentsStandardValueController ??=
                                        FormFieldController<String>(
                                      _model.undergarmentsStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.undergarmentsStandard,
                                    ),
                                    options: ['FIA 8856-2000', 'FIA 8856-2018'],
                                    onChanged: (val) => editState(() =>
                                        _model.undergarmentsStandardValue =
                                            val),
                                    width:
                                        scrutinyFormWidth(context) * 1.0,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText: 'Select Undergarments Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    isOverButton: false,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                              StyledDivider(
                                thickness: 2.0,
                                indent: 50.0,
                                endIndent: 50.0,
                                color: FlutterFlowTheme.of(context).alternate,
                                lineStyle: DividerLineStyle.dashed,
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            10.0, 0.0, 0.0, 0.0),
                                        child: Text(
                                          'GLOVES STANDARD',
                                          style: FlutterFlowTheme.of(context)
                                              .labelMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                fontSize: 14.0,
                                                letterSpacing: 1.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                      if (currentUserDocument?.role ==
                                          UserRole.Scruitneer)
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 5.0, 0.0),
                                          child: AuthUserStreamWidget(
                                            builder: (context) => Theme(
                                              data: ThemeData(
                                                checkboxTheme:
                                                    CheckboxThemeData(
                                                  visualDensity: VisualDensity.standard,
                                                  materialTapTargetSize: MaterialTapTargetSize.padded,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4.0),
                                                  ),
                                                ),
                                                unselectedWidgetColor:
                                                    FlutterFlowTheme.of(context)
                                                        .accent2,
                                              ),
                                              child: Checkbox(
                                                value: _model
                                                        .glovesCheckboxValue ??=
                                                    adultDriverScrutinycheckDriverScrutinyRow?.isGlovesChecked ?? false,
                                                onChanged: (newValue) async {
                                                  editState(() => _model
                                                          .glovesCheckboxValue =
                                                      newValue!);
                                                },
                                                side: BorderSide(
                                                        width: 2,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .accent2,
                                                      ),
                                                activeColor:
                                                    FlutterFlowTheme.of(context)
                                                        .primary,
                                                checkColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryText,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  AppShakeTarget(key: _glovesStandardKey, child: FlutterFlowDropDown<String>(
                                    controller:
                                        _model.glovesStandardValueController ??=
                                            FormFieldController<String>(
                                      _model.glovesStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.glovesStandard,
                                    ),
                                    options: ['FIA 8856-2000', 'FIA 8856-2018'],
                                    onChanged: (val) => editState(
                                        () => _model.glovesStandardValue = val),
                                    width: double.infinity,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText: 'Select Gloves Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Padding(
                                        padding: EdgeInsetsDirectional.fromSTEB(
                                            10.0, 0.0, 0.0, 0.0),
                                        child: Text(
                                          'SHOES STANDARD',
                                          style: FlutterFlowTheme.of(context)
                                              .labelMedium
                                              .override(
                                                font: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .labelMedium
                                                          .fontStyle,
                                                ),
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                fontSize: 14.0,
                                                letterSpacing: 1.0,
                                                fontWeight: FontWeight.w600,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .labelMedium
                                                        .fontStyle,
                                              ),
                                        ),
                                      ),
                                      if (currentUserDocument?.role ==
                                          UserRole.Scruitneer)
                                        Padding(
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 5.0, 0.0),
                                          child: AuthUserStreamWidget(
                                            builder: (context) => Theme(
                                              data: ThemeData(
                                                checkboxTheme:
                                                    CheckboxThemeData(
                                                  visualDensity: VisualDensity.standard,
                                                  materialTapTargetSize: MaterialTapTargetSize.padded,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4.0),
                                                  ),
                                                ),
                                                unselectedWidgetColor:
                                                    FlutterFlowTheme.of(context)
                                                        .accent2,
                                              ),
                                              child: Checkbox(
                                                value: _model
                                                        .shoesCheckboxValue ??=
                                                    adultDriverScrutinycheckDriverScrutinyRow?.isShoesChecked ?? false,
                                                onChanged: (newValue) async {
                                                  editState(() => _model
                                                          .shoesCheckboxValue =
                                                      newValue!);
                                                },
                                                side: BorderSide(
                                                        width: 2,
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .accent2,
                                                      ),
                                                activeColor:
                                                    FlutterFlowTheme.of(context)
                                                        .primary,
                                                checkColor:
                                                    FlutterFlowTheme.of(context)
                                                        .secondaryText,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  AppShakeTarget(key: _shoesStandardKey, child: FlutterFlowDropDown<String>(
                                    controller:
                                        _model.shoesStandardValueController ??=
                                            FormFieldController<String>(
                                      _model.shoesStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.shoesStandard,
                                    ),
                                    options: ['FIA 8856-2000', 'FIA 8856-2018'],
                                    onChanged: (val) => editState(
                                        () => _model.shoesStandardValue = val),
                                    width:
                                        scrutinyFormWidth(context) * 1.0,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText: 'Select Shoes Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment:
                                    (FFMainAxisAlignment.start).flutterValue,
                                crossAxisAlignment:
                                    (FFCrossAxisAlignment.start).flutterValue,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Padding(
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        10.0, 0.0, 0.0, 0.0),
                                    child: Text(
                                      'SOCKS STANDARD',
                                      style: FlutterFlowTheme.of(context)
                                          .labelMedium
                                          .override(
                                            font: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .labelMedium
                                                      .fontStyle,
                                            ),
                                            color: FlutterFlowTheme.of(context)
                                                .primaryText,
                                            fontSize: 14.0,
                                            letterSpacing: 1.0,
                                            fontWeight: FontWeight.w600,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelMedium
                                                    .fontStyle,
                                          ),
                                    ),
                                  ),
                                  AppShakeTarget(key: _socksStandardKey, child: FlutterFlowDropDown<String>(
                                    controller:
                                        _model.socksStandardValueController ??=
                                            FormFieldController<String>(
                                      _model.socksStandardValue ??=
                                          adultDriverScrutinycheckDriverScrutinyRow
                                              ?.socksStandard,
                                    ),
                                    options: ['FIA 8856-2000', 'FIA 8856-2018'],
                                    onChanged: (val) => editState(
                                        () => _model.socksStandardValue = val),
                                    width:
                                        scrutinyFormWidth(context) * 1.0,
                                    height: 40.0,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .override(
                                          color: FlutterFlowTheme.of(context).primaryText,
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.normal,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .bodyMedium
                                                  .fontStyle,
                                        ),
                                    hintText: 'Select Socks Standard',
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: FlutterFlowTheme.of(context).secondaryText,
                                      size: 24.0,
                                    ),
                                    fillColor: FlutterFlowTheme.of(context).secondaryBackground,
                                    elevation: 2.0,
                                    borderColor: FlutterFlowTheme.of(context).alternate,
                                    borderWidth: 1.0,
                                    borderRadius: 10.0,
                                    margin: EdgeInsets.all(10.0),
                                    hidesUnderline: true,
                                    isOverButton: false,
                                    disabled: driverLocked,
                                    isSearchable: false,
                                    isMultiSelect: false,
                                  )),
                                ].divide(SizedBox(height: 6.0)),
                              ),
                            ].divide(SizedBox(height: 10.0)),
                          ),
                        ),
                      ),
                      if (currentUserDocument?.role == UserRole.Scruitneer)
                        AppShakeTarget(key: _driverSignatureKey, child: AuthUserStreamWidget(
                          builder: (context) => Container(
                            width: scrutinyFormWidth(context) * 1.0,
                            height: 250.0,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .primaryBackground,
                              borderRadius: BorderRadius.circular(10.0),
                              border: Border.all(
                                color: FlutterFlowTheme.of(context).alternate,
                                width: 1.5,
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'DRIVER SIGNATURE',
                                    style: FlutterFlowTheme.of(context)
                                        .labelMedium
                                        .override(
                                          font: GoogleFonts.inter(
                                            fontWeight: FontWeight.w600,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .labelMedium
                                                    .fontStyle,
                                          ),
                                          fontSize: 14.0,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.w600,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .labelMedium
                                                  .fontStyle,
                                        ),
                                  ),
                                  InkWell(
                                    splashColor: Colors.transparent,
                                    focusColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    highlightColor: Colors.transparent,
                                    onTap: () async {
                                      await showModalBottomSheet(
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        enableDrag: false,
                                        context: context,
                                        builder: (context) {
                                          return WebViewAware(
                                            child: GestureDetector(
                                              onTap: () {
                                                FocusScope.of(context)
                                                    .unfocus();
                                                FocusManager
                                                    .instance.primaryFocus
                                                    ?.unfocus();
                                              },
                                              child: Padding(
                                                padding:
                                                    MediaQuery.viewInsetsOf(
                                                        context),
                                                child: Container(
                                                  height:
                                                      MediaQuery.sizeOf(context)
                                                              .height *
                                                          0.5,
                                                  child:
                                                      SignatureComponentWidget(),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      )
                                          .then((value) => safeSetState(() =>
                                              _model.returnedSignatureCopy =
                                                  signatureAfterSheet(
                                                      _model.returnedSignatureCopy,
                                                      value)));

                                      if (_model.psSignature != _model.returnedSignatureCopy) {
                                        markEdited();
                                      }
                                      _model.psSignature =
                                          _model.returnedSignatureCopy;
                                      safeSetState(() {});

                                      safeSetState(() {});
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(),
                                      child: Builder(
                                        builder: (context) {
                                          if (_model.psSignature != null &&
                                              _model.psSignature != '') {
                                            return ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8.0),
                                              child: Image.network(
                                                getCORSProxyUrl(
                                                  _model.psSignature!,
                                                ),
                                                width:
                                                    scrutinyFormWidth(context) *
                                                        1.0,
                                                height: 200.0,
                                                fit: BoxFit.contain,
                                                loadingBuilder: scrutinySignatureLoading,
                                                errorBuilder: scrutinySignatureError,
                                              ),
                                            );
                                          } else if (adultDriverScrutinycheckDriverScrutinyRow
                                                      ?.driverSignature !=
                                                  null &&
                                              adultDriverScrutinycheckDriverScrutinyRow
                                                      ?.driverSignature !=
                                                  '') {
                                            return ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8.0),
                                              child: Image.network(
                                                getCORSProxyUrl(
                                                  adultDriverScrutinycheckDriverScrutinyRow!
                                                      .driverSignature!,
                                                ),
                                                width:
                                                    scrutinyFormWidth(context) *
                                                        1.0,
                                                height: 200.0,
                                                fit: BoxFit.contain,
                                                loadingBuilder: scrutinySignatureLoading,
                                                errorBuilder: scrutinySignatureError,
                                              ),
                                            );
                                          } else {
                                            return ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8.0),
                                              child: Image.asset(
                                                'assets/images/Tap_here_to_Sign.png',
                                                width:
                                                    scrutinyFormWidth(context) *
                                                        1.0,
                                                height: 200.0,
                                                fit: BoxFit.cover,
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                  Divider(
                                    height: 1.0,
                                    thickness: 1.0,
                                    color:
                                        FlutterFlowTheme.of(context).alternate,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )),
                      if (currentUserDocument?.role == UserRole.Scruitneer)
                        Padding(
                          padding: EdgeInsets.all(4.0),
                          child: AuthUserStreamWidget(
                            builder: (context) => Container(
                              width: scrutinyFormWidth(context) * 1.0,
                              decoration: BoxDecoration(
                                color: FlutterFlowTheme.of(context)
                                    .secondaryBackground,
                                borderRadius: BorderRadius.circular(20.0),
                                border: Border.all(
                                  color: FlutterFlowTheme.of(context).alternate,
                                  width: 1.0,
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Padding(
                                      padding: EdgeInsetsDirectional.fromSTEB(
                                          0.0, 0.0, 0.0, 12.0),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.max,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Scrutiny Result',
                                            style: FlutterFlowTheme.of(context)
                                                .titleMedium
                                                .override(
                                                  font: GoogleFonts.interTight(
                                                    fontWeight: FontWeight.bold,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .titleMedium
                                                            .fontStyle,
                                                  ),
                                                  color: FlutterFlowTheme.of(
                                                          context)
                                                      .primaryText,
                                                  letterSpacing: 0.0,
                                                  fontWeight: FontWeight.bold,
                                                  fontStyle:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .titleMedium
                                                          .fontStyle,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Divider(
                                      height: 1.0,
                                      thickness: 1.0,
                                      color: FlutterFlowTheme.of(context)
                                          .alternate,
                                    ),
                                    Padding(
                                      padding: EdgeInsetsDirectional.fromSTEB(
                                          0.0, 12.0, 0.0, 12.0),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          Column(
                                            mainAxisSize: MainAxisSize.max,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        0.0, 0.0, 0.0, 4.0),
                                                child: Text(
                                                  'Scrutineer Name',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .labelMedium
                                                      .override(
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .secondaryText,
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
                                                      ),
                                                ),
                                              ),
                                              // Not typable (user 2026-12-19): Save
                                              // stores the logged-in scrutineer's name.
                                              TextFormField(
                                                onChanged: (_) => markEdited(),
                                                readOnly: true,
                                                showCursor: false,
                                                enableInteractiveSelection: false,
                                                controller: _model
                                                        .scrutineerNameTextController ??=
                                                    TextEditingController(
                                                  text: adultDriverScrutinycheckDriverScrutinyRow
                                                                  ?.scrutinisedBy !=
                                                              null &&
                                                          adultDriverScrutinycheckDriverScrutinyRow
                                                                  ?.scrutinisedBy !=
                                                              ''
                                                      ? adultDriverScrutinycheckDriverScrutinyRow
                                                          ?.scrutinisedBy
                                                      : currentUserDisplayName,
                                                ),
                                                focusNode: _model
                                                    .scrutineerNameFocusNode,
                                                obscureText: false,
                                                decoration: InputDecoration(
                                                  hintText: 'Enter name',
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .alternate,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  errorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: Colors.transparent,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  focusedErrorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: Colors.transparent,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  filled: true,
                                                  fillColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .primaryBackground,
                                                  contentPadding:
                                                      EdgeInsetsDirectional
                                                          .fromSTEB(12.0, 10.0,
                                                              12.0, 10.0),
                                                ),
                                                style:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .override(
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
                                                validator: _model
                                                    .scrutineerNameTextControllerValidator
                                                    .asValidator(context),
                                              ),
                                            ],
                                          ),
                                          Column(
                                            mainAxisSize: MainAxisSize.max,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        0.0, 0.0, 0.0, 4.0),
                                                child: Text(
                                                  'Check Date',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .labelMedium
                                                      .override(
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .secondaryText,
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
                                                      ),
                                                ),
                                              ),
                                              TextFormField(
                                                onChanged: (_) => markEdited(),
                                                controller:
                                                    _model.textController5 ??=
                                                        TextEditingController(
                                                  text: adultDriverScrutinycheckDriverScrutinyRow
                                                              ?.scrutinisedAt !=
                                                          null
                                                      ? dateTimeFormat(
                                                          kScrutinyCheckDateFormat,
                                                          adultDriverScrutinycheckDriverScrutinyRow
                                                              ?.scrutinisedAt)
                                                      : dateTimeFormat(
                                                          kScrutinyCheckDateFormat,
                                                          getCurrentTimestamp),
                                                ),
                                                focusNode:
                                                    _model.textFieldFocusNode,
                                                readOnly: true,
                                                obscureText: false,
                                                decoration: InputDecoration(
                                                  hintText: 'DD / MM / YYYY',
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .alternate,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  errorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: Colors.transparent,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  focusedErrorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: Colors.transparent,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  filled: true,
                                                  fillColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .primaryBackground,
                                                  contentPadding:
                                                      EdgeInsetsDirectional
                                                          .fromSTEB(12.0, 10.0,
                                                              12.0, 10.0),
                                                ),
                                                style:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .override(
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
                                                keyboardType:
                                                    TextInputType.datetime,
                                                validator: _model
                                                    .textController5Validator
                                                    .asValidator(context),
                                              ),
                                            ],
                                          ),
                                          Column(
                                            mainAxisSize: MainAxisSize.max,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding: EdgeInsetsDirectional
                                                    .fromSTEB(
                                                        0.0, 0.0, 0.0, 4.0),
                                                child: Text(
                                                  'Comments',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .labelMedium
                                                      .override(
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .secondaryText,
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
                                                      ),
                                                ),
                                              ),
                                              TextFormField(
                                                controller: _model
                                                        .remarksTextFieldTextController ??=
                                                    TextEditingController(
                                                  text:
                                                      adultDriverScrutinycheckDriverScrutinyRow
                                                          ?.remarks,
                                                ),
                                                focusNode: _model
                                                    .remarksTextFieldFocusNode,
                                                onChanged: (_) {
                                                  markEdited();
                                                  EasyDebounce.debounce(
                                                  '_model.remarksTextFieldTextController',
                                                  Duration(milliseconds: 2000),
                                                  () => safeSetState(() {}),
                                                );
                                                },
                                                obscureText: false,
                                                decoration: InputDecoration(
                                                  hintText: 'Any remarks...',
                                                  enabledBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .alternate,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  focusedBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .primary,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  errorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: Colors.transparent,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  focusedErrorBorder:
                                                      OutlineInputBorder(
                                                    borderSide: BorderSide(
                                                      color: Colors.transparent,
                                                      width: 1.0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8.0),
                                                  ),
                                                  filled: true,
                                                  fillColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .primaryBackground,
                                                  contentPadding:
                                                      EdgeInsetsDirectional
                                                          .fromSTEB(12.0, 10.0,
                                                              12.0, 10.0),
                                                  suffixIcon: _model
                                                          .remarksTextFieldTextController!
                                                          .text
                                                          .isNotEmpty
                                                      ? InkWell(
                                                          onTap: () async {
                                                            _model
                                                                .remarksTextFieldTextController
                                                                ?.clear();
                                                            editState(() {});
                                                          },
                                                          child: Icon(
                                                            Icons.clear,
                                                            size: 22,
                                                          ),
                                                        )
                                                      : null,
                                                ),
                                                style:
                                                    FlutterFlowTheme.of(context)
                                                        .bodyMedium
                                                        .override(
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
                                                maxLines: 3,
                                                minLines: 3,
                                                validator: _model
                                                    .remarksTextFieldTextControllerValidator
                                                    .asValidator(context),
                                              ),
                                            ],
                                          ),
                                          Divider(
                                            height: 1.0,
                                            thickness: 1.0,
                                            color: FlutterFlowTheme.of(context)
                                                .alternate,
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.max,
                                            children: [
                                              Expanded(
                                                child: Builder(
                                                  builder: (context) {
                                                    if (valueOrDefault<bool>(
                                                      (valueOrDefault<bool>(
                                                                _model
                                                                    .helmetCheckboxValue,
                                                                false,
                                                              ) ||
                                                              valueOrDefault<
                                                                  bool>(
                                                                adultDriverScrutinycheckDriverScrutinyRow
                                                                    ?.isHelmetChecked,
                                                                false,
                                                              )) &&
                                                          (valueOrDefault<bool>(
                                                                _model
                                                                    .overallsCheckboxValue,
                                                                false,
                                                              ) ||
                                                              valueOrDefault<
                                                                  bool>(
                                                                adultDriverScrutinycheckDriverScrutinyRow
                                                                    ?.isOverallsChecked,
                                                                false,
                                                              )) &&
                                                          (valueOrDefault<bool>(
                                                                _model
                                                                    .glovesCheckboxValue,
                                                                false,
                                                              ) ||
                                                              valueOrDefault<
                                                                  bool>(
                                                                adultDriverScrutinycheckDriverScrutinyRow
                                                                    ?.isGlovesChecked,
                                                                false,
                                                              )) &&
                                                          (valueOrDefault<bool>(
                                                                _model
                                                                    .shoesCheckboxValue,
                                                                false,
                                                              ) ||
                                                              valueOrDefault<
                                                                  bool>(
                                                                adultDriverScrutinycheckDriverScrutinyRow
                                                                    ?.isShoesChecked,
                                                                false,
                                                              )) &&
                                                          (valueOrDefault<bool>(
                                                                _model
                                                                    .fhrbodyProtectCheckboxValue,
                                                                false,
                                                              ) ||
                                                              valueOrDefault<
                                                                  bool>(
                                                                adultDriverScrutinycheckDriverScrutinyRow
                                                                    ?.isBodyProtChecked,
                                                                false,
                                                              )) &&
                                                          (_model.remarksTextFieldTextController
                                                                      .text !=
                                                                  ''),
                                                      false,
                                                    )) {
                                                      return Material(
                                                        color:
                                                            Colors.transparent,
                                                        child: SwitchListTile
                                                            .adaptive(
                                                          value: _model
                                                                  .workSwitchListTileValue ??=
                                                              adultDriverScrutinycheckDriverScrutinyRow?.passed ?? false,
                                                          onChanged:
                                                              (newValue) async {
                                                            editState(() =>
                                                                _model.workSwitchListTileValue =
                                                                    newValue);
                                                          },
                                                          title: Text(
                                                            'Scrutiny OK ',
                                                            style: FlutterFlowTheme
                                                                    .of(context)
                                                                .titleLarge
                                                                .override(
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .titleLarge
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .titleLarge
                                                                      .fontStyle,
                                                                ),
                                                          ),
                                                          subtitle: Text(
                                                            'All Checks are done',
                                                            style: FlutterFlowTheme
                                                                    .of(context)
                                                                .labelMedium
                                                                .override(
                                                                  letterSpacing:
                                                                      0.0,
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelMedium
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .labelMedium
                                                                      .fontStyle,
                                                                ),
                                                          ),
                                                          tileColor: FlutterFlowTheme
                                                                  .of(context)
                                                              .secondaryBackground,
                                                          activeThumbColor:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .alternate,
                                                          activeTrackColor:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .primary,
                                                          dense: false,
                                                          controlAffinity:
                                                              ListTileControlAffinity
                                                                  .trailing,
                                                        ),
                                                      );
                                                    } else {
                                                      return Opacity(
                                                        opacity: 0.2,
                                                        child: Padding(
                                                          padding:
                                                              EdgeInsetsDirectional
                                                                  .fromSTEB(
                                                                      10.0,
                                                                      0.0,
                                                                      0.0,
                                                                      0.0),
                                                          child: Container(
                                                            width: scrutinyFormWidth(context) *
                                                                1.0,
                                                            height: 100.0,
                                                            decoration:
                                                                BoxDecoration(
                                                              color: FlutterFlowTheme
                                                                      .of(context)
                                                                  .secondaryBackground,
                                                            ),
                                                            child: Column(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .center,
                                                              crossAxisAlignment:
                                                                  CrossAxisAlignment
                                                                      .start,
                                                              children: [
                                                                Text(
                                                                  'Scrutiny Pending',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .inter(
                                                                          fontWeight:
                                                                              FontWeight.w600,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        fontSize:
                                                                            20.0,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight:
                                                                            FontWeight.w600,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                                Text(
                                                                  'Update Remarks.',
                                                                  style: FlutterFlowTheme.of(
                                                                          context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .inter(
                                                                          fontWeight:
                                                                              FontWeight.w500,
                                                                          fontStyle: FlutterFlowTheme.of(context)
                                                                              .bodyMedium
                                                                              .fontStyle,
                                                                        ),
                                                                        fontSize:
                                                                            16.0,
                                                                        letterSpacing:
                                                                            0.0,
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                        fontStyle: FlutterFlowTheme.of(context)
                                                                            .bodyMedium
                                                                            .fontStyle,
                                                                      ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),
                                        ].divide(SizedBox(height: 5.0)),
                                      ),
                                    ),
                                  ].divide(SizedBox(height: 0.0)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (driverLocked) ScrutinyApprovedNotice(),
                      if (adultDriverScrutinycheckDriverScrutinyRow?.passed ==
                          true)
                        Material(
                          color: Colors.transparent,
                          elevation: 10.0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          child: Container(
                            width: scrutinyFormWidth(context) * 0.6,
                            // Grows with large text / zoom instead of overflowing.
                            constraints: const BoxConstraints(minHeight: 40.0),
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context).success,
                              borderRadius: BorderRadius.circular(16.0),
                            ),
                            child: Align(
                              alignment: AlignmentDirectional(0.0, 0.0),
                              child: Text(
                                'Driver Check Passed',
                                textAlign: TextAlign.center,
                                style: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .override(
                                      font: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .bodyMedium
                                            .fontStyle,
                                      ),
                                      fontSize: 18.0,
                                      letterSpacing: 0.0,
                                      fontWeight: FontWeight.w600,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Builder(
                            builder: (context) {
                              if (currentUserDocument?.role ==
                                  UserRole.Driver) {
                                return Row(
                                  mainAxisSize: MainAxisSize.max,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    if (showDriverScrutinyActions(
                                          isSubmited: adultDriverScrutinycheckDriverScrutinyRow?.isSubmited,
                                          locked: driverLocked))
                                      FFButtonWidget(
                                        onPressed: () async {
                                          if (!_beginSave(context)) {
                                            return;
                                          }
                                          try {
                                            await DriverScrutinyTable().update(
                                            data: {
                                              'helmet_standard':
                                                  _model.helmetStandardValue,
                                              'helmet_serial_number': _model
                                                  .helmetSerialNumberTextController
                                                  .text,
                                              'overalls_standard': _model
                                                  .overallProtStandardValue,
                                              'overalls_serial_number': _model
                                                  .overallProtSerialNumberTextController
                                                  .text,
                                              'gloves_standard':
                                                  _model.glovesStandardValue,
                                              'shoes_standard':
                                                  _model.shoesStandardValue,
                                              'body_protection_standard':
                                                  _model.fhrStandardValue,
                                              'body_protection_serial_number':
                                                  _model
                                                      .fhrSerialNumberTextController
                                                      .text,
                                              'socks_standard':
                                                  _model.socksStandardValue,
                                              'undergarments_standard': _model
                                                  .undergarmentsStandardValue,
                                              'balaclava_standard':
                                                  _model.balaclavaStandardValue,
                                            },
                                            matchingRows: (rows) =>
                                                rows.eqOrNull(
                                              'id',
                                              widget.driverScrutinyID,
                                            ),
                                          );
                                          } catch (_) {
                                            if (context.mounted) {
                                              showAppMessage(context, kScrutinySaveFailedMessage);
                                            }
                                            return;
                                          } finally {
                                            _saving = false;
                                          }
                                          if (!context.mounted) {
                                            return;
                                          }
                                          showAppMessage(context, kDriverDraftSavedMessage,
                                              type: AppMessageType.success);
                                          _draftTick.show();
                                          _reloadRows();
                                        },
                                        text: 'Save Draft',
                                        successTick: _draftTick,
                                        options: FFButtonOptions(
                                          height: 48.0,
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  16.0, 0.0, 16.0, 0.0),
                                          iconPadding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          color: FlutterFlowTheme.of(context)
                                              .primary,
                                          textStyle: FlutterFlowTheme.of(
                                                  context)
                                              .titleSmall
                                              .override(
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                letterSpacing: 0.0,
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .titleSmall
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .titleSmall
                                                        .fontStyle,
                                              ),
                                          elevation: 10.0,
                                          borderRadius:
                                              BorderRadius.circular(18.0),
                                        ),
                                      ),
                                    if (showDriverScrutinyActions(
                                          isSubmited: adultDriverScrutinycheckDriverScrutinyRow?.isSubmited,
                                          locked: driverLocked))
                                      FFButtonWidget(
                                        onPressed: () async {
                                          _model.formValidate = true;
                                          if (_model.formKey.currentState ==
                                                  null ||
                                              !_model.formKey.currentState!
                                                  .validate()) {
                                            _model.formValidate = false;
                                          }
                                          final missingStandards = adultMissingStandards(
                                            helmet: _model.helmetStandardValue,
                                            fhr: _model.fhrStandardValue,
                                            overalls: _model.overallProtStandardValue,
                                            balaclava: _model.balaclavaStandardValue,
                                            undergarments: _model.undergarmentsStandardValue,
                                            gloves: _model.glovesStandardValue,
                                            shoes: _model.shoesStandardValue,
                                            socks: _model.socksStandardValue,
                                          );
                                          if (missingStandards.isNotEmpty) {
                                            showAppMessage(
                                                context, missingStandardsMessage(missingStandards));
                                            _model.formValidate = false;
                                          }
                                          if (_model.formValidate!) {
                                            var confirmDialogResponse =
                                                await showScrutinyConfirmDialog(
                                                  context,
                                                  title: kDriverSubmitConfirmTitle,
                                                  message: kDriverSubmitConfirmMessage,
                                                );
                                            if (confirmDialogResponse) {
                                              if (!_beginSave(context)) {
                                                return;
                                              }
                                              try {
                                                await DriverScrutinyTable()
                                                  .update(
                                                data: {
                                                  'helmet_standard': _model
                                                      .helmetStandardValue,
                                                  'helmet_serial_number': _model
                                                      .helmetSerialNumberTextController
                                                      .text,
                                                  'overalls_standard': _model
                                                      .overallProtStandardValue,
                                                  'overalls_serial_number': _model
                                                      .overallProtSerialNumberTextController
                                                      .text,
                                                  'gloves_standard': _model
                                                      .glovesStandardValue,
                                                  'shoes_standard':
                                                      _model.shoesStandardValue,
                                                  'body_protection_standard':
                                                      _model.fhrStandardValue,
                                                  'body_protection_serial_number':
                                                      _model
                                                          .fhrSerialNumberTextController
                                                          .text,
                                                  'socks_standard':
                                                      _model.socksStandardValue,
                                                  'undergarments_standard': _model
                                                      .undergarmentsStandardValue,
                                                  'balaclava_standard': _model
                                                      .balaclavaStandardValue,
                                                  'isSubmited': true,
                                                },
                                                matchingRows: (rows) =>
                                                    rows.eqOrNull(
                                                  'id',
                                                  widget.driverScrutinyID,
                                                ),
                                              );
                                              } catch (_) {
                                                if (context.mounted) {
                                                  showAppMessage(context, kScrutinySaveFailedMessage);
                                                }
                                                return;
                                              } finally {
                                                _saving = false;
                                              }
                                              if (!context.mounted) {
                                                return;
                                              }
                                              context.goNamed(UserEventsListPageWidget.routeName);
                                            }
                                          } else {
                                            await showScrutinyInfoDialog(
                                              context,
                                              title: kDriverDetailsMissingTitle,
                                              message: kDriverDetailsMissingMessage,
                                            );
                                            if (mounted) {
                                              _revealSubmitProblems();
                                            }
                                          }

                                          safeSetState(() {});
                                        },
                                        text: 'Submit for Scrutiny',
                                        options: FFButtonOptions(
                                          height: 48.0,
                                          padding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  16.0, 0.0, 16.0, 0.0),
                                          iconPadding:
                                              EdgeInsetsDirectional.fromSTEB(
                                                  0.0, 0.0, 0.0, 0.0),
                                          color: FlutterFlowTheme.of(context)
                                              .primary,
                                          textStyle: FlutterFlowTheme.of(
                                                  context)
                                              .titleSmall
                                              .override(
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                letterSpacing: 0.0,
                                                fontWeight:
                                                    FlutterFlowTheme.of(context)
                                                        .titleSmall
                                                        .fontWeight,
                                                fontStyle:
                                                    FlutterFlowTheme.of(context)
                                                        .titleSmall
                                                        .fontStyle,
                                              ),
                                          elevation: 10.0,
                                          borderRadius:
                                              BorderRadius.circular(18.0),
                                        ),
                                      ),
                                  ].divide(SizedBox(width: 20.0)),
                                );
                              } else {
                                return FFButtonWidget(
                                  onPressed: () async {
                                    // Driver signature is drawn at scrutiny; required to approve.
                                    if (scrutineerSignatureMissingForApproval(
                                      passed: _model.workSwitchListTileValue,
                                      drawnSignature: _model.psSignature,
                                      savedSignature: adultDriverScrutinycheckDriverScrutinyRow?.driverSignature,
                                    )) {
                                      showAppMessage(context, kDriverSignatureRequiredMessage);
                                      unawaited(revealFirstProblem(_driverSignatureKey));
                                      return;
                                    }
                                    if (!_beginSave(context)) {
                                      return;
                                    }
                                    var duplicateGear = '';
                                    try {
                                      _model.customGearSerialscheck =
                                        await actions.checkDuplicateGearSerials(
                                      widget.eventRegID ?? '',
                                      _model.helmetSerialNumberTextController
                                          .text,
                                      _model
                                          .overallProtSerialNumberTextController
                                          .text,
                                      '',
                                      '',
                                      _model.fhrSerialNumberTextController.text,
                                      true,
                                    );
                                      duplicateGear = _model.customGearSerialscheck ?? '';
                                      if (duplicateGear == '') {
                                        await DriverScrutinyTable().update(
                                        data: {
                                          'helmet_serial_number': _model
                                              .helmetSerialNumberTextController
                                              .text,
                                          'overalls_standard':
                                              _model.overallProtStandardValue,
                                          'overalls_serial_number': _model
                                              .overallProtSerialNumberTextController
                                              .text,
                                          'gloves_standard':
                                              _model.glovesStandardValue,
                                          'shoes_standard':
                                              _model.shoesStandardValue,
                                          'body_protection_standard':
                                              _model.fhrStandardValue,
                                          'body_protection_serial_number':
                                              _model
                                                  .fhrSerialNumberTextController
                                                  .text,
                                          'helmet_standard':
                                              _model.helmetStandardValue,
                                          'socks_standard':
                                              _model.socksStandardValue,
                                          'undergarments_standard':
                                              _model.undergarmentsStandardValue,
                                          'balaclava_standard':
                                              _model.balaclavaStandardValue,
                                          ...driverScrutineerResultData(
                                            drawnSignature: _model.psSignature,
                                            savedSignature: adultDriverScrutinycheckDriverScrutinyRow?.driverSignature,
                                            scrutinisedBy: currentUserDisplayName,
                                            passed: _model.workSwitchListTileValue,
                                            scrutinisedAt: getCurrentTimestamp,
                                            remarks: _model.remarksTextFieldTextController.text,
                                            helmetChecked: _model.helmetCheckboxValue,
                                            overallsChecked: _model.overallsCheckboxValue,
                                            glovesChecked: _model.glovesCheckboxValue,
                                            shoesChecked: _model.shoesCheckboxValue,
                                            bodyProtChecked: _model.fhrbodyProtectCheckboxValue,
                                          ),
                                        },
                                        matchingRows: (rows) => rows.eqOrNull(
                                          'id',
                                          widget.driverScrutinyID,
                                        ),
                                      );
                                      await EventRegistrationsTable().update(
                                        data: {
                                          'driverOK': valueOrDefault<bool>(
                                            _model.workSwitchListTileValue,
                                            false,
                                          ),
                                        },
                                        matchingRows: (rows) => rows.eqOrNull(
                                          'id',
                                          widget.eventRegID,
                                        ),
                                      );
                                      _model.queriedOKNOK =
                                          await EventRegistrationsTable()
                                              .queryRows(
                                        queryFn: (q) => q.eqOrNull(
                                          'id',
                                          widget.eventRegID,
                                        ),
                                      );
                                      await EventRegistrationsTable().update(
                                        data: {
                                          'isScrutineerOK': driverScrutineerOk(
                                            kartOK: _model.queriedOKNOK?.firstOrNull?.kartOK,
                                            driverOK: _model.queriedOKNOK?.firstOrNull?.driverOK,
                                          ),
                                        },
                                        matchingRows: (rows) => rows.eqOrNull(
                                          'id',
                                          widget.eventRegID,
                                        ),
                                      );
                                      }
                                    } catch (_) {
                                      if (context.mounted) {
                                        showAppMessage(context, kScrutinySaveFailedMessage);
                                      }
                                      return;
                                    } finally {
                                      _saving = false;
                                    }
                                    if (!context.mounted) {
                                      return;
                                    }
                                    if (duplicateGear != '') {
                                      // Same rule as before: duplicate serials → two notices, no save.
                                      await showScrutinyInfoDialog(
                                        context,
                                        title: kDriverDuplicateGearTitle,
                                        message: duplicateGear,
                                      );
                                      if (!context.mounted) {
                                        return;
                                      }
                                      await showScrutinyInfoDialog(
                                        context,
                                        title: kDriverChangesNotSavedTitle,
                                        message: kDriverChangesNotSavedMessage,
                                      );
                                      if (mounted) {
                                        _revealDuplicateGear(duplicateGear);
                                      }
                                      return;
                                    }
                                    showAppMessage(context, kDriverScrutinySavedMessage,
                                        type: AppMessageType.success);
                                    _approvalsTick.show();
                                    _reloadRows();
                                  },
                                  text: 'Save Approvals',
                                  successTick: _approvalsTick,
                                  options: FFButtonOptions(
                                    height: 48.0,
                                    padding: EdgeInsetsDirectional.fromSTEB(
                                        16.0, 0.0, 16.0, 0.0),
                                    iconPadding: EdgeInsetsDirectional.fromSTEB(
                                        0.0, 0.0, 0.0, 0.0),
                                    color: FlutterFlowTheme.of(context).primary,
                                    textStyle: FlutterFlowTheme.of(context)
                                        .titleSmall
                                        .override(
                                          color: FlutterFlowTheme.of(context)
                                              .primaryText,
                                          letterSpacing: 0.0,
                                          fontWeight:
                                              FlutterFlowTheme.of(context)
                                                  .titleSmall
                                                  .fontWeight,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .titleSmall
                                                  .fontStyle,
                                        ),
                                    elevation: 10.0,
                                    borderRadius: BorderRadius.circular(18.0),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                      Container(
                        width: scrutinyFormWidth(context) * 0.95,
                        height: 100.0,
                        decoration: BoxDecoration(),
                      ),
                      Container(
                        width: 1.0,
                        height: 1.0,
                        child: custom_widgets.BackButtonOverrider(
                          width: 1.0,
                          height: 1.0,
                          // Back / iOS swipe-back pops like the arrow; onBack runs when
                          // there are unsaved changes (asks) or no page below (URL).
                          canPop: canLeaveFreely,
                          onBack: () => leavePage(ifNoPageBelow: () {
                            if (currentUserDocument?.role == UserRole.Driver) {
                              context.goNamed(
                                UserHomePageWidget.routeName,
                                queryParameters: {
                                  'eventUID': serializeParam(
                                    FFAppState().userChoosenEvent,
                                    ParamType.String,
                                  ),
                                }.withoutNulls,
                              );
                            } else {
                              context.safePop();
                            }
                          }),
                        ),
                      ),
                    ]
                        .divide(SizedBox(height: 25.0))
                        .addToStart(SizedBox(height: 24.0))
                        .addToEnd(SizedBox(height: 40.0)),
                  ),
                  ),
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
