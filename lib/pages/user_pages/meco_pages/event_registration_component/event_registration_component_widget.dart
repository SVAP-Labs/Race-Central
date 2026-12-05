import '/auth/firebase_auth/auth_util.dart';
import '/components/app_message.dart';
import '/components/status_chip.dart';
import '/pages/user_pages/meco_pages/meco_form_helpers.dart';
import '/pages/user_pages/registration_form_helpers.dart';
import '/backend/backend.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'event_registration_component_model.dart';
export 'event_registration_component_model.dart';

/// Create a component which gets the data from user like Entry Category
/// dropDown , Entry Competition Number .
///
/// with a Button called cancel and Register for scruitny .
class EventRegistrationComponentWidget extends StatefulWidget {
  const EventRegistrationComponentWidget({
    super.key,
    required this.pEventUD,
    required this.pChmpshipID,
    required this.pBanner,
    required this.pLateFeeDate,
    required this.eventpColour,
    required this.eventpText,
    this.eventNote,
    bool? enableNote,
  }) : this.enableNote = enableNote ?? false;

  final String? pEventUD;
  final String? pChmpshipID;
  final String? pBanner;
  final DateTime? pLateFeeDate;
  final String? eventpColour;
  final String? eventpText;
  final String? eventNote;
  final bool enableNote;

  @override
  State<EventRegistrationComponentWidget> createState() =>
      _EventRegistrationComponentWidgetState();
}

class _EventRegistrationComponentWidgetState
    extends State<EventRegistrationComponentWidget> {
  late EventRegistrationComponentModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => EventRegistrationComponentModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  /// Categories of the event, queried once (M8). No event id: no query
  /// (`eqOrNull` would drop the filter and list every category, M2).
  Future<List<EventCategoriesRow>> _categoriesFuture() {
    if (!hasMatchId(widget.pEventUD)) {
      return _model.categoriesFuture ??=
          Future.value(<EventCategoriesRow>[]);
    }
    return _model.categoriesFuture ??= EventCategoriesTable().queryRows(
      queryFn: (q) => q
          .eqOrNull(
            'event_id',
            widget.pEventUD,
          )
          .order('category_order', ascending: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EventCategoriesRow>>(
      future: _categoriesFuture(),
      builder: (context, snapshot) {
        // Category query failed: a message instead of an endless spinner
        // (M8); tap to try again.
        if (snapshot.hasError) {
          return Padding(
            padding: EdgeInsets.all(24.0),
            child: StatusChip(
              type: AppMessageType.error,
              icon: Icons.error_outline_rounded,
              label:
                  'Could not load the categories. Tap here to try again.',
              onTap: () => safeSetState(() => _model.categoriesFuture = null),
            ),
          );
        }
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
        List<EventCategoriesRow> containerEventCategoriesRowList =
            snapshot.data!;

        return Container(
          decoration: BoxDecoration(
            color: Colors.transparent,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
              boxShadow: [
                BoxShadow(
                  blurRadius: 8.0,
                  color: FlutterFlowTheme.of(context)
                      .tertiary
                      .withValues(alpha: 0.14),
                  offset: Offset(
                    0.0,
                    -2.0,
                  ),
                  spreadRadius: 0.0,
                )
              ],
              borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
            ),
            child: Form(
              key: _model.formKey,
              autovalidateMode: AutovalidateMode.disabled,
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(24.0, 24.0, 24.0, 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      excludeSemantics: true,
                      child: Container(
                        width: 40.0,
                        height: 4.0,
                        decoration: BoxDecoration(
                          color: FlutterFlowTheme.of(context).alternate,
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                      ),
                    ),
                    Text(
                      'Event Registration',
                      style:
                          FlutterFlowTheme.of(context).headlineSmall.override(
                                letterSpacing: 0.0,
                                fontWeight: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .fontWeight,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .fontStyle,
                              ),
                    ),
                    Text(
                      'Please fill in the details below to register for the event.',
                      style: FlutterFlowTheme.of(context).labelMedium.override(
                            fontSize: 12.0,
                            letterSpacing: 0.0,
                            fontWeight: FlutterFlowTheme.of(context)
                                .labelMedium
                                .fontWeight,
                            fontStyle: FlutterFlowTheme.of(context)
                                .labelMedium
                                .fontStyle,
                          ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Entry Category',
                          style:
                              FlutterFlowTheme.of(context).bodyMedium.override(
                                    font: GoogleFonts.inter(
                                      fontWeight: FontWeight.w500,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.w500,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                        ),
                        Container(
                          width: double.infinity,
                          height: 56.0,
                          decoration: BoxDecoration(
                            color:
                                FlutterFlowTheme.of(context).primaryBackground,
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: FlutterFlowTheme.of(context).alternate,
                              width: 1.0,
                            ),
                          ),
                          child: FlutterFlowDropDown<String>(
                            controller: _model.categoryValueController ??=
                                FormFieldController<String>(null),
                            options: containerEventCategoriesRowList
                                .map((e) => e.categoryName)
                                .toList(),
                            onChanged: (val) =>
                                safeSetState(() => _model.categoryValue = val),
                            width: 200.0,
                            height: 40.0,
                            textStyle: FlutterFlowTheme.of(context)
                                .bodyMedium
                                .override(
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                            hintText: 'Select Category...',
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: FlutterFlowTheme.of(context).secondaryText,
                              size: 24.0,
                            ),
                            fillColor: FlutterFlowTheme.of(context)
                                .secondaryBackground,
                            elevation: 2.0,
                            borderColor: Colors.transparent,
                            borderWidth: 0.0,
                            borderRadius: 8.0,
                            margin: EdgeInsetsDirectional.fromSTEB(
                                12.0, 0.0, 12.0, 0.0),
                            hidesUnderline: true,
                            isOverButton: false,
                            isSearchable: false,
                            isMultiSelect: false,
                          ),
                        ),
                      ].divide(SizedBox(height: 8.0)),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Team Name',
                          style:
                              FlutterFlowTheme.of(context).bodyMedium.override(
                                    font: GoogleFonts.inter(
                                      fontWeight: FontWeight.w500,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                                    letterSpacing: 0.0,
                                    fontWeight: FontWeight.w500,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                        ),
                        Container(
                          width: double.infinity,
                          height: 56.0,
                          decoration: BoxDecoration(
                            color:
                                FlutterFlowTheme.of(context).primaryBackground,
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: FlutterFlowTheme.of(context).alternate,
                              width: 1.0,
                            ),
                          ),
                          child: StreamBuilder<
                              List<RacingControlAppSupportRecord>>(
                            stream: queryRacingControlAppSupportRecord(
                              singleRecord: true,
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
                                          FlutterFlowTheme.of(context).primary,
                                      size: 40.0,
                                    ),
                                  ),
                                );
                              }
                              List<RacingControlAppSupportRecord>
                                  teamNameRacingControlAppSupportRecordList =
                                  snapshot.data!;
                              // Return an empty Container when the item does not exist.
                              if (snapshot.data!.isEmpty) {
                                return Container();
                              }
                              final teamNameRacingControlAppSupportRecord =
                                  teamNameRacingControlAppSupportRecordList
                                          .isNotEmpty
                                      ? teamNameRacingControlAppSupportRecordList
                                          .first
                                      : null;

                              return FlutterFlowDropDown<String>(
                                controller: _model.teamNameValueController ??=
                                    FormFieldController<String>(null),
                                options: teamNameRacingControlAppSupportRecord!
                                    .kartingTeams,
                                onChanged: (val) => safeSetState(
                                    () => _model.teamNameValue = val),
                                width: 200.0,
                                height: 40.0,
                                textStyle: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .override(
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .fontStyle,
                                    ),
                                hintText: 'Select Team...',
                                icon: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: FlutterFlowTheme.of(context)
                                      .secondaryText,
                                  size: 24.0,
                                ),
                                fillColor: FlutterFlowTheme.of(context)
                                    .secondaryBackground,
                                elevation: 2.0,
                                borderColor: Colors.transparent,
                                borderWidth: 0.0,
                                borderRadius: 8.0,
                                margin: EdgeInsetsDirectional.fromSTEB(
                                    12.0, 0.0, 12.0, 0.0),
                                hidesUnderline: true,
                                isOverButton: false,
                                isSearchable: false,
                                isMultiSelect: false,
                              );
                            },
                          ),
                        ),
                      ].divide(SizedBox(height: 8.0)),
                    ),
                    if (_model.formError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: StatusChip(
                          type: AppMessageType.error,
                          icon: Icons.error_outline_rounded,
                          label: _model.formError!,
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
 flex: 2,
 child: FFButtonWidget(
                          onPressed: () async {
                            Navigator.pop(context);
                          },
                          text: 'Cancel',
                          options: FFButtonOptions(
                            height: 48.0,
                            padding: EdgeInsets.all(8.0),
                            iconPadding: EdgeInsetsDirectional.fromSTEB(
                                0.0, 0.0, 0.0, 0.0),
                            color:
                                FlutterFlowTheme.of(context).primaryBackground,
                            textStyle: FlutterFlowTheme.of(context)
                                .titleSmall
                                .override(
                                  color: FlutterFlowTheme.of(context)
                                      .secondaryText,
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .fontStyle,
                                ),
                            elevation: 5.0,
                            borderSide: BorderSide(
                              color: FlutterFlowTheme.of(context).alternate,
                              width: 1.0,
                            ),
                            borderRadius: BorderRadius.circular(25.0),
                            hoverColor: FlutterFlowTheme.of(context).error,
                          ),
                        ),
),
                        Expanded(
 flex: 3,
 child: FFButtonWidget(
                          onPressed: () async {
                            // Category and team are both required (M4, as in
                            // the IAME sheet): no query or insert without them.
                            if ((_model.categoryValue ?? '').isEmpty) {
                              safeSetState(() => _model.formError =
                                  'Please choose your entry category.');
                              return;
                            }
                            if ((_model.teamNameValue ?? '').isEmpty) {
                              safeSetState(() => _model.formError =
                                  'Please choose your team.');
                              return;
                            }
                            // Never query or insert without the driver and
                            // event ids (M2).
                            final driverId = valueOrDefault(
                                currentUserDocument?.supaBaseUID, '');
                            if (!hasMatchId(driverId) ||
                                !hasMatchId(widget.pEventUD)) {
                              safeSetState(() => _model.formError =
                                  kRegistrationMissingIdMessage);
                              return;
                            }
                            safeSetState(() => _model.formError = null);
                            try {
                              _model.queryExistingApplication =
                                  await EventRegistrationsTable().queryRows(
                                queryFn: (q) => q
                                    .eqOrNull(
                                      'driver_id',
                                      driverId,
                                    )
                                    .eqOrNull(
                                      'event_id',
                                      widget.pEventUD,
                                    )
                                    .eqOrNull(
                                      'category',
                                      _model.categoryValue,
                                    ),
                              );
                            } catch (_) {
                              safeSetState(() => _model.formError =
                                  kRegistrationSaveFailedMessage);
                              return;
                            }
                            if (_model.queryExistingApplication?.firstOrNull !=
                                null) {
                              safeSetState(() => _model.formError =
                                  'You have already registered for this category in this event.');
                            } else {
                              var confirmDialogResponse = await showDialog<
                                      bool>(
                                    context: context,
                                    builder: (alertDialogContext) {
                                      return WebViewAware(
                                        child: AlertDialog(
                                          title:
                                              Text('Register for this event?'),
                                          content: Text(
                                              'This creates your entry form. You can complete it now or later from Registered Events.'),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.pop(
                                                  alertDialogContext, false),
                                              child: Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.pop(
                                                  alertDialogContext, true),
                                              child: Text('Register'),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ) ??
                                  false;
                              if (confirmDialogResponse) {
                                try {
                                  _model.entryApplicationCreated =
                                      await EventRegistrationsTable()
                                          .insert(mecoNewEntryData(
                                    driverId: driverId,
                                    eventId: widget.pEventUD,
                                    category: _model.categoryValue,
                                    teamName: _model.teamNameValue,
                                    championshipId: widget.pChmpshipID,
                                    now: getCurrentTimestamp,
                                  ));
                                } catch (_) {
                                  // Insert failed: message, Register stays
                                  // usable (M3).
                                  safeSetState(() => _model.formError =
                                      kRegistrationSaveFailedMessage);
                                  return;
                                }
                                if (!context.mounted) {
                                  return;
                                }
                                showAppMessage(
                                  context,
                                  'Entry form created. Please complete all pages and submit it.',
                                  type: AppMessageType.success,
                                );

                                context.goNamed(
                                  MecoRegistrationWidget.routeName,
                                  queryParameters: {
                                    'eventID': serializeParam(
                                      _model.entryApplicationCreated?.eventId,
                                      ParamType.String,
                                    ),
                                    'driverID': serializeParam(
                                      _model.entryApplicationCreated?.driverId,
                                      ParamType.String,
                                    ),
                                    'category': serializeParam(
                                      _model.entryApplicationCreated?.category,
                                      ParamType.String,
                                    ),
                                    'banner': serializeParam(
                                      widget.pBanner,
                                      ParamType.String,
                                    ),
                                    'lateFeeDate': serializeParam(
                                      widget.pLateFeeDate,
                                      ParamType.DateTime,
                                    ),
                                    'eventpColour': serializeParam(
                                      widget.eventpColour,
                                      ParamType.String,
                                    ),
                                    'eventpText': serializeParam(
                                      widget.eventpText,
                                      ParamType.String,
                                    ),
                                    'eventNote': serializeParam(
                                      widget.eventNote,
                                      ParamType.String,
                                    ),
                                    'enableNote': serializeParam(
                                      widget.enableNote,
                                      ParamType.bool,
                                    ),
                                  }.withoutNulls,
                                );
                              } else {
                                Navigator.pop(context);
                              }
                            }

                            safeSetState(() {});
                          },
                          text: 'Register',
                          options: FFButtonOptions(
                            height: 48.0,
                            padding: EdgeInsets.all(8.0),
                            iconPadding: EdgeInsetsDirectional.fromSTEB(
                                0.0, 0.0, 0.0, 0.0),
                            color: eventAccent(context, widget.eventpColour),
                            textStyle: FlutterFlowTheme.of(context)
                                .titleSmall
                                .override(
                                  color: onAccent(eventAccent(
                                      context, widget.eventpColour)),
                                  letterSpacing: 0.0,
                                ),
                            elevation: 2.0,
                            borderRadius: BorderRadius.circular(25.0),
                          ),
                        ),
),
                      ].divide(SizedBox(width: 12.0)),
                    ),
                    Container(
                      width: 80.0,
                      height: 80.0,
                      decoration: BoxDecoration(
                        color: FlutterFlowTheme.of(context).secondaryBackground,
                      ),
                    ),
                  ].divide(SizedBox(height: 20.0)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
