import '/components/app_message.dart';
import '/components/register_sheet.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/app_form_feedback.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'iame_event_registration_model.dart';
export 'iame_event_registration_model.dart';

/// IAME Register sheet: creates the driver's entry for a category and opens its
/// form.
class IameEventRegistrationWidget extends StatefulWidget {
  const IameEventRegistrationWidget({
    super.key,
    required this.pEventUD,
    required this.pChmpshipID,
    required this.pBanner,
    required this.pLateFeeDate,
    required this.eventpColour,
    required this.eventpText,
    required this.eventPayQR,
  });

  final String? pEventUD;
  final String? pChmpshipID;
  final String? pBanner;
  final DateTime? pLateFeeDate;
  final String? eventpColour;
  final String? eventpText;
  final String? eventPayQR;

  @override
  State<IameEventRegistrationWidget> createState() =>
      _IameEventRegistrationWidgetState();
}

class _IameEventRegistrationWidgetState
    extends State<IameEventRegistrationWidget> {
  late IameEventRegistrationModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => IameEventRegistrationModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  /// Checks the choices, asks to confirm, creates the entry and opens its form.
  Future<void> _register() async {
    // Category and team are both required (user,
    // 2026-11-28): Register does nothing without them.
    if ((_model.categoryValue ?? '').isEmpty) {
      safeSetState(
          () => _model.formError = 'Please choose your entry category.');
      revealFirstProblem(_model.categoryShakeKey);
      return;
    }
    if ((_model.teamNameValue ?? '').isEmpty) {
      safeSetState(() => _model.formError = 'Please choose your team.');
      revealFirstProblem(_model.teamNameShakeKey);
      return;
    }
    safeSetState(() => _model.formError = null);
    _model.queryExistingApplication = await EventRegistrationsTable().queryRows(
      queryFn: (q) => q
          .eqOrNull(
            'driver_id',
            valueOrDefault(currentUserDocument?.supaBaseUID, ''),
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
    if (_model.queryExistingApplication?.firstOrNull != null) {
      safeSetState(() => _model.formError =
          'You have already registered for this category in this event.');
      revealFirstProblem(_model.categoryShakeKey);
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
        _model.entryApplicationCreated =
            await EventRegistrationsTable().insert({
          'driver_id': valueOrDefault(currentUserDocument?.supaBaseUID, ''),
          'event_id': widget.pEventUD,
          'category': _model.categoryValue,
          'registered_at': supaSerialize<DateTime>(getCurrentTimestamp),
          'teamName': _model.teamNameValue,
          'status': 'pending_submission',
          'championship_id': widget.pChmpshipID,
        });
        showAppMessage(
          context,
          'Entry form created. Please complete all pages and submit it.',
          type: AppMessageType.success,
        );

        context.goNamed(
          IameRegistrationWidget.routeName,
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
            'paymentQR': serializeParam(
              widget.eventPayQR,
              ParamType.String,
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
      future: EventCategoriesTable().queryRows(
        queryFn: (q) => q
            .eqOrNull(
              'event_id',
              widget.pEventUD,
            )
            .order('category_order', ascending: true),
      ),
      builder: (context, snapshot) {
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
              wrapBox: (box) =>
                  AppShakeTarget(key: _model.categoryShakeKey, child: box),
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
              wrapBox: (box) =>
                  AppShakeTarget(key: _model.teamNameShakeKey, child: box),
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
                    options: snapshot.data!.first.iameKartingTeams,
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
