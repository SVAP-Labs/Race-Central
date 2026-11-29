import '/components/app_message.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'weighment_print_helpers.dart';
import 'weighment_print_sheet_model.dart';
export 'weighment_print_sheet_model.dart';

class WeighmentPrintSheetWidget extends StatefulWidget {
  const WeighmentPrintSheetWidget({
    super.key,
    required this.eventID,
  });

  final String? eventID;

  @override
  State<WeighmentPrintSheetWidget> createState() =>
      _WeighmentPrintSheetWidgetState();
}

class _WeighmentPrintSheetWidgetState extends State<WeighmentPrintSheetWidget> {
  late WeighmentPrintSheetModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => WeighmentPrintSheetModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  /// The sheet's own Scaffold; its context finds the sheet's messenger, so
  /// messages show inside the sheet (B1). The State's context is above it.
  final _sheetScaffoldKey = GlobalKey<ScaffoldState>();

  void _message(String text, {AppMessageType type = AppMessageType.error}) =>
      showAppMessage(_sheetScaffoldKey.currentContext ?? context, text,
          type: type);

  /// Print: makes the sheet for the ticked races. Ignores taps while one is
  /// being made; messages for no race ticked, nothing found, or failure (WS2).
  Future<void> _print() async {
    if (_model.printing) {
      return;
    }
    final raceIds = _model.selectedRaceIds.toList();
    if (!hasSelectedRace(raceIds)) {
      _message(kWeighmentSelectRaceMessage, type: AppMessageType.info);
      return;
    }
    _model.printing = true;
    try {
      final printed = await actions.generateWeighmentSheet(
        widget.eventID!,
        'https://storage.googleapis.com/flutterflow-io-6f20.appspot.com/projects/race-control-30psne/assets/ybulnsp12bqa/FMSCI_logo.jpg',
        raceIds,
      );
      if (!printed && mounted) {
        _message(kWeighmentNothingToPrintMessage);
      }
    } catch (_) {
      if (mounted) {
        _message(kWeighmentFailedMessage);
      }
    } finally {
      _model.printing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Own messenger + scaffold so messages show inside the bottom sheet, not
    // behind it on the page underneath.
    return ScaffoldMessenger(
        child: Scaffold(
      key: _sheetScaffoldKey,
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      body: Container(
      width: MediaQuery.sizeOf(context).width * 1.0,
      height: MediaQuery.sizeOf(context).height * 1.0,
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).secondaryBackground,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          Container(
            width: MediaQuery.sizeOf(context).width * 1.0,
            height: 450.0,
            child: custom_widgets.RaceSelector(
              width: MediaQuery.sizeOf(context).width * 1.0,
              height: 450.0,
              eventId: widget.eventID!,
              onSelectionChanged: (selectedRaceIds) async {
                _model.selectedRaceIds =
                    selectedRaceIds.toList().cast<String>();
                safeSetState(() {});
              },
            ),
          ),
          Container(
            width: MediaQuery.sizeOf(context).width * 1.0,
            height: 50.0,
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: (FFMainAxisAlignment.spaceEvenly).flutterValue,
              children: [
                FFButtonWidget(
                  // Closes the sheet (WS1).
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  text: 'Cancel',
                  options: FFButtonOptions(
                    height: 40.0,
                    padding:
                        EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
                    iconPadding:
                        EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
                    color: FlutterFlowTheme.of(context).secondaryBackground,
                    textStyle: FlutterFlowTheme.of(context).titleSmall.override(
                          font: GoogleFonts.interTight(
                            fontWeight: FlutterFlowTheme.of(context)
                                .titleSmall
                                .fontWeight,
                            fontStyle: FlutterFlowTheme.of(context)
                                .titleSmall
                                .fontStyle,
                          ),
                          color: FlutterFlowTheme.of(context).primaryText,
                          letterSpacing: 0.0,
                          fontWeight: FlutterFlowTheme.of(context)
                              .titleSmall
                              .fontWeight,
                          fontStyle:
                              FlutterFlowTheme.of(context).titleSmall.fontStyle,
                        ),
                    elevation: 0.0,
                    borderSide: BorderSide(
                      color: Color(0xFFA8A8A8),
                    ),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
                FFButtonWidget(
                  onPressed: _print,
                  text: 'Print',
                  options: FFButtonOptions(
                    height: 40.0,
                    padding:
                        EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
                    iconPadding:
                        EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
                    color: FlutterFlowTheme.of(context).primary,
                    textStyle: FlutterFlowTheme.of(context).titleSmall.override(
                          font: GoogleFonts.interTight(
                            fontWeight: FlutterFlowTheme.of(context)
                                .titleSmall
                                .fontWeight,
                            fontStyle: FlutterFlowTheme.of(context)
                                .titleSmall
                                .fontStyle,
                          ),
                          color: FlutterFlowTheme.of(context).primaryText,
                          letterSpacing: 0.0,
                          fontWeight: FlutterFlowTheme.of(context)
                              .titleSmall
                              .fontWeight,
                          fontStyle:
                              FlutterFlowTheme.of(context).titleSmall.fontStyle,
                        ),
                    elevation: 0.0,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    ));
  }
}
