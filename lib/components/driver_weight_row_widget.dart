import '/backend/supabase/supabase.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/custom_functions.dart' as functions;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'driver_weight_row_model.dart';
export 'driver_weight_row_model.dart';

/// Driver row on Weight Check: enter and save measured weight; background
/// shows status.
class DriverWeightRowWidget extends StatefulWidget {
  const DriverWeightRowWidget({
    super.key,
    String? resultId,
    int? entryNumber,
    String? driverName,
    double? minimumWeight,
    double? measuredWeight,
  })  : this.resultId = resultId ?? '',
        this.entryNumber = entryNumber ?? 0,
        this.driverName = driverName ?? '',
        this.minimumWeight = minimumWeight ?? 0.0,
        this.measuredWeight = measuredWeight ?? 0.0;

  final String resultId;
  final int entryNumber;
  final String driverName;
  final double minimumWeight;
  final double measuredWeight;

  @override
  State<DriverWeightRowWidget> createState() => _DriverWeightRowWidgetState();
}

class _DriverWeightRowWidgetState extends State<DriverWeightRowWidget> {
  late DriverWeightRowModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => DriverWeightRowModel());

    _model.weightInputTextController ??=
        TextEditingController(text: widget.measuredWeight.toString());
    _model.weightInputFocusNode ??= FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: () {
          if (functions.weightStatus(
                  _model.savedWeight == ''
                      ? '${widget.measuredWeight.toString()}'
                      : _model.savedWeight,
                  widget.minimumWeight) ==
              'UNDER') {
            return Color(0x40E5484D);
          } else if (functions.weightStatus(
                  _model.savedWeight == ''
                      ? '${widget.measuredWeight.toString()}'
                      : _model.savedWeight,
                  widget.minimumWeight) ==
              'OK') {
            return Color(0x4030A46C);
          } else {
            return FlutterFlowTheme.of(context).secondaryBackground;
          }
        }(),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: FlutterFlowTheme.of(context).alternate,
          width: 1.0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
          crossAxisAlignment: (FFCrossAxisAlignment.start).flutterValue,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
              crossAxisAlignment: (FFCrossAxisAlignment.center).flutterValue,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '#${widget.entryNumber.toString()}',
                  maxLines: 1,
                  style: FlutterFlowTheme.of(context).titleMedium.override(
                        font: GoogleFonts.interTight(
                          fontWeight: FlutterFlowTheme.of(context)
                              .titleMedium
                              .fontWeight,
                          fontStyle: FlutterFlowTheme.of(context)
                              .titleMedium
                              .fontStyle,
                        ),
                        color: FlutterFlowTheme.of(context).secondaryText,
                        letterSpacing: 0.0,
                        fontWeight:
                            FlutterFlowTheme.of(context).titleMedium.fontWeight,
                        fontStyle:
                            FlutterFlowTheme.of(context).titleMedium.fontStyle,
                      ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    widget.driverName,
                    maxLines: 1,
                    style: FlutterFlowTheme.of(context).titleSmall.override(
                          font: GoogleFonts.interTight(
                            fontWeight: FlutterFlowTheme.of(context)
                                .titleSmall
                                .fontWeight,
                            fontStyle: FlutterFlowTheme.of(context)
                                .titleSmall
                                .fontStyle,
                          ),
                          letterSpacing: 0.0,
                          fontWeight: FlutterFlowTheme.of(context)
                              .titleSmall
                              .fontWeight,
                          fontStyle:
                              FlutterFlowTheme.of(context).titleSmall.fontStyle,
                        ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ].divide(SizedBox(width: 8.0)),
            ),
            Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
              crossAxisAlignment: (FFCrossAxisAlignment.center).flutterValue,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  flex: 1,
                  child: Text(
                    'Min ${widget.minimumWeight.toString()} kg  |  Last ${_model.savedWeight == '' ? '${widget.measuredWeight.toString()}' : _model.savedWeight} kg',
                    maxLines: 2,
                    style: FlutterFlowTheme.of(context).bodySmall.override(
                          font: GoogleFonts.inter(
                            fontWeight: FlutterFlowTheme.of(context)
                                .bodySmall
                                .fontWeight,
                            fontStyle: FlutterFlowTheme.of(context)
                                .bodySmall
                                .fontStyle,
                          ),
                          color: FlutterFlowTheme.of(context).secondaryText,
                          letterSpacing: 0.0,
                          fontWeight:
                              FlutterFlowTheme.of(context).bodySmall.fontWeight,
                          fontStyle:
                              FlutterFlowTheme.of(context).bodySmall.fontStyle,
                        ),
                  ),
                ),
                Container(
                  width: 96.0,
                  child: TextFormField(
                    controller: _model.weightInputTextController,
                    focusNode: _model.weightInputFocusNode,
                    onFieldSubmitted: (_) async {
                      if (functions.weightStatus(
                              _model.weightInputTextController.text,
                              widget.minimumWeight) ==
                          'UNDER') {
                        await RaceResultsTable().update(
                          data: {
                            'measuredWeight': double.tryParse(
                                _model.weightInputTextController.text),
                          },
                          matchingRows: (rows) => rows.eqOrNull(
                            'result_id',
                            widget.resultId,
                          ),
                        );
                        _model.savedWeight =
                            _model.weightInputTextController.text;
                        safeSetState(() {});
                        safeSetState(() {
                          _model.weightInputTextController?.clear();
                        });
                        await showDialog(
                          context: context,
                          builder: (alertDialogContext) {
                            return WebViewAware(
                              child: AlertDialog(
                                title: Text('Underweight!'),
                                content: Text(
                                    '${widget.driverName}: ${_model.savedWeight} kg is below the minimum of ${widget.minimumWeight.toString()} kg. Weight saved.'),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(alertDialogContext),
                                    child: Text('OK'),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      } else {
                        if (functions.weightStatus(
                                _model.weightInputTextController.text,
                                widget.minimumWeight) ==
                            'OK') {
                          await RaceResultsTable().update(
                            data: {
                              'measuredWeight': double.tryParse(
                                  _model.weightInputTextController.text),
                            },
                            matchingRows: (rows) => rows.eqOrNull(
                              'result_id',
                              widget.resultId,
                            ),
                          );
                          _model.savedWeight =
                              _model.weightInputTextController.text;
                          safeSetState(() {});
                          safeSetState(() {
                            _model.weightInputTextController?.clear();
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Weight saved',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Enter a valid weight (0 - 5000 kg)',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                        }
                      }

                      safeSetState(() {});
                    },
                    obscureText: false,
                    decoration: InputDecoration(
                      hintText: 'kg',
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0x00000000),
                          width: 1.0,
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4.0),
                          topRight: Radius.circular(4.0),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0x00000000),
                          width: 1.0,
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4.0),
                          topRight: Radius.circular(4.0),
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0x00000000),
                          width: 1.0,
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4.0),
                          topRight: Radius.circular(4.0),
                        ),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderSide: BorderSide(
                          color: Color(0x00000000),
                          width: 1.0,
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4.0),
                          topRight: Radius.circular(4.0),
                        ),
                      ),
                      filled: true,
                    ),
                    style: TextStyle(),
                    keyboardType: (FFKeyboardType.number).flutterValue,
                    validator: _model.weightInputTextControllerValidator
                        .asValidator(context),
                  ),
                ),
                FlutterFlowIconButton(
                  borderRadius: 8.0,
                  buttonSize: 40.0,
                  fillColor: FlutterFlowTheme.of(context).primary,
                  icon: Icon(
                    Icons.save,
                    color: FlutterFlowTheme.of(context).secondaryText,
                    size: 22.0,
                  ),
                  onPressed: () async {
                    if (functions.weightStatus(
                            _model.weightInputTextController.text,
                            widget.minimumWeight) ==
                        'UNDER') {
                      await RaceResultsTable().update(
                        data: {
                          'measuredWeight': double.tryParse(
                              _model.weightInputTextController.text),
                        },
                        matchingRows: (rows) => rows.eqOrNull(
                          'result_id',
                          widget.resultId,
                        ),
                      );
                      _model.savedWeight =
                          _model.weightInputTextController.text;
                      safeSetState(() {});
                      await showDialog(
                        context: context,
                        builder: (alertDialogContext) {
                          return WebViewAware(
                            child: AlertDialog(
                              title: Text('Underweight!'),
                              content: Text(
                                  '${widget.driverName}: ${_model.savedWeight} kg is below the minimum of ${widget.minimumWeight.toString()} kg. Weight saved.'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(alertDialogContext),
                                  child: Text('OK'),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    } else {
                      if (functions.weightStatus(
                              _model.weightInputTextController.text,
                              widget.minimumWeight) ==
                          'OK') {
                        await RaceResultsTable().update(
                          data: {
                            'measuredWeight': double.tryParse(
                                _model.weightInputTextController.text),
                          },
                          matchingRows: (rows) => rows.eqOrNull(
                            'result_id',
                            widget.resultId,
                          ),
                        );
                        _model.savedWeight =
                            _model.weightInputTextController.text;
                        safeSetState(() {});
                        safeSetState(() {
                          _model.weightInputTextController?.clear();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Weight saved',
                              style: TextStyle(),
                            ),
                            duration: Duration(milliseconds: 4000),
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Enter a valid weight (0 - 5000 kg)',
                              style: TextStyle(),
                            ),
                            duration: Duration(milliseconds: 4000),
                          ),
                        );
                      }
                    }

                    safeSetState(() {});
                  },
                ),
              ].divide(SizedBox(width: 8.0)),
            ),
          ].divide(SizedBox(height: 8.0)),
        ),
      ),
    );
  }
}
