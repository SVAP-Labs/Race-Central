import '/auth/firebase_auth/auth_util.dart';
import '/components/app_message.dart';
import '/components/register_sheet.dart';
import '/components/status_chip.dart';
import '/pages/user_pages/meco_pages/meco_form_helpers.dart';
import '/pages/user_pages/registration_form_helpers.dart';
import '/backend/backend.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'event_registration_component_model.dart';
export 'event_registration_component_model.dart';

/// MECO Register sheet: creates the driver's entry for a category and opens its
/// form.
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
      return _model.categoriesFuture ??= Future.value(<EventCategoriesRow>[]);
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

  /// Checks the choices, asks to confirm, creates the entry and opens its form.
  Future<void> _register() async {
    // Category and team are both required (M4, as in
    // the IAME sheet): no query or insert without them.
    if ((_model.categoryValue ?? '').isEmpty) {
      safeSetState(
          () => _model.formError = 'Please choose your entry category.');
      return;
    }
    if ((_model.teamNameValue ?? '').isEmpty) {
      safeSetState(() => _model.formError = 'Please choose your team.');
      return;
    }
    // Never query or insert without the driver and
    // event ids (M2).
    final driverId = valueOrDefault(currentUserDocument?.supaBaseUID, '');
    if (!hasMatchId(driverId) || !hasMatchId(widget.pEventUD)) {
      safeSetState(() => _model.formError = kRegistrationMissingIdMessage);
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
      safeSetState(() => _model.formError = kRegistrationSaveFailedMessage);
      return;
    }
    if (_model.queryExistingApplication?.firstOrNull != null) {
      safeSetState(() => _model.formError =
          'You have already registered for this category in this event.');
    } else {
      var confirmDialogResponse = await showDialog<bool>(
            context: context,
            builder: (alertDialogContext) {
              return WebViewAware(
                child: AlertDialog(
                  title: Text('Register for this event?'),
                  content: Text(
                      'This creates your entry form. You can complete it now or later from Registered Events.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(alertDialogContext, false),
                      child: Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(alertDialogContext, true),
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
              await EventRegistrationsTable().insert(mecoNewEntryData(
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
          safeSetState(() => _model.formError = kRegistrationSaveFailedMessage);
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
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EventCategoriesRow>>(
      future: _categoriesFuture(),
      builder: (context, snapshot) {
        // Category query failed: a message instead of an endless spinner
        // (M8); tap to try again.
        if (snapshot.hasError) {
          return RegisterSheetSurface(
            child: StatusChip(
              type: AppMessageType.error,
              icon: Icons.error_outline_rounded,
              label: 'Could not load the categories. Tap here to try again.',
              onTap: () => safeSetState(() => _model.categoriesFuture = null),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const RegisterSheetLoading();
        }
        return RegisterSheet(
          formKey: _model.formKey,
          error: _model.formError,
          onRegister: _register,
          fields: [
            RegisterSheetField(
              label: 'Entry Category',
              child: RegisterSheetDropdown(
                controller: _model.categoryValueController ??=
                    FormFieldController<String>(null),
                options: snapshot.data!.map((e) => e.categoryName).toList(),
                hint: 'Select Category...',
                onChanged: (val) =>
                    safeSetState(() => _model.categoryValue = val),
              ),
            ),
            RegisterSheetField(
              label: 'Team Name',
              child: StreamBuilder<List<RacingControlAppSupportRecord>>(
                stream: queryRacingControlAppSupportRecord(
                  singleRecord: true,
                ),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return SpinKitWave(
                      color: FlutterFlowTheme.of(context).primary,
                      size: 32.0,
                    );
                  }
                  // Empty box when the support record does not exist.
                  if (snapshot.data!.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return RegisterSheetDropdown(
                    controller: _model.teamNameValueController ??=
                        FormFieldController<String>(null),
                    options: snapshot.data!.first.kartingTeams,
                    hint: 'Select Team...',
                    onChanged: (val) =>
                        safeSetState(() => _model.teamNameValue = val),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
