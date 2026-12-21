import '/components/app_message.dart';
import '/components/register_sheet.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'j_k_registration_component_model.dart';
export 'j_k_registration_component_model.dart';

/// JK Register sheet: creates the driver's entry for a category and opens its
/// form.
class JKRegistrationComponentWidget extends StatefulWidget {
  const JKRegistrationComponentWidget({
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
  State<JKRegistrationComponentWidget> createState() =>
      _JKRegistrationComponentWidgetState();
}

class _JKRegistrationComponentWidgetState
    extends State<JKRegistrationComponentWidget> {
  late JKRegistrationComponentModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => JKRegistrationComponentModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  /// Checks the choices, asks to confirm, creates the entry and opens its form.
  Future<void> _register() async {
    // A double tap must not insert two rows.
    if (_model.isBusy) {
      return;
    }
    // `category` is NOT NULL in the DB: without a
    // category the insert would fail (user 2026-11-29).
    if ((_model.categoryValue ?? '').isEmpty) {
      safeSetState(() => _model.formError = 'Please choose a category.');
      return;
    }
    safeSetState(() {
      _model.formError = null;
      _model.isBusy = true;
    });
    try {
      _model.queryExistingApplication =
          await EventRegistrationsTable().queryRows(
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
            'You have already registered for this category in this event. Check the Registered Events tab.');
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
                        onPressed: () =>
                            Navigator.pop(alertDialogContext, false),
                        child: Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(alertDialogContext, true),
                        child: Text('Confirm'),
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
            // Stored as UTC, like IAME (B3).
            'registered_at':
                supaSerialize<DateTime>(getCurrentTimestamp.toUtc()),
            'status': 'pending_submission',
            'championship_id': widget.pChmpshipID,
          });
          if (!context.mounted) {
            return;
          }
          showAppMessage(
            context,
            'Entry form created. Please complete all pages and submit it.',
            type: AppMessageType.success,
          );

          context.goNamed(
            JKRegistrationWidget.routeName,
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
              'eventpColour': serializeParam(
                widget.eventpColour,
                ParamType.String,
              ),
              'eventpText': serializeParam(
                widget.eventpText,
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
        } else {
          Navigator.pop(context);
        }
      }
    } catch (_) {
      if (context.mounted) {
        safeSetState(() => _model.formError =
            'Could not create the entry form. Please check your connection and try again.');
      }
    } finally {
      _model.isBusy = false;
    }

    safeSetState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EventCategoriesRow>>(
      future: _model.categoriesFuture ??= EventCategoriesTable().queryRows(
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
              child: RegisterSheetDropdown(
                controller: _model.categoryValueController ??=
                    FormFieldController<String>(null),
                options: snapshot.data!.map((e) => e.categoryName).toList(),
                hint: 'Select Category...',
                onChanged: (val) => safeSetState(() {
                  _model.categoryValue = val;
                  _model.formError = null;
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}
