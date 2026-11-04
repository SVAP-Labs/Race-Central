import '/backend/supabase/supabase.dart';
import '/components/driver_weight_row_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'weight_check_model.dart';
export 'weight_check_model.dart';

/// Scrutineer weigh-in: pick category and race, then record each driver
/// measured weight.
class WeightCheckWidget extends StatefulWidget {
  const WeightCheckWidget({
    super.key,
    this.eventID,
  });

  final String? eventID;

  static String routeName = 'weightCheck';
  static String routePath = '/weightCheck';

  @override
  State<WeightCheckWidget> createState() => _WeightCheckWidgetState();
}

class _WeightCheckWidgetState extends State<WeightCheckWidget> {
  late WeightCheckModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => WeightCheckModel());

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
          backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
          automaticallyImplyLeading: true,
          title: Text(
            'Weight Check',
            style: FlutterFlowTheme.of(context).titleLarge.override(
                  font: GoogleFonts.interTight(
                    fontWeight: FontWeight.w600,
                    fontStyle:
                        FlutterFlowTheme.of(context).titleLarge.fontStyle,
                  ),
                  fontSize: 22.0,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w600,
                  fontStyle: FlutterFlowTheme.of(context).titleLarge.fontStyle,
                ),
          ),
          actions: [],
          centerTitle: true,
          elevation: 0.0,
        ),
        body: SafeArea(
          top: true,
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
              crossAxisAlignment: (FFCrossAxisAlignment.center).flutterValue,
              textBaseline: TextBaseline.alphabetic,
              children: [
                FutureBuilder<List<EventCategoriesRow>>(
                  future: EventCategoriesTable().queryRows(
                    queryFn: (q) => q
                        .eqOrNull(
                          'event_id',
                          widget.eventID,
                        )
                        .order('category_order', ascending: true),
                  ),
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
                    List<EventCategoriesRow>
                        categoryDropdownEventCategoriesRowList = snapshot.data!;

                    return FlutterFlowDropDown<String>(
                      controller: _model.categoryDropdownValueController ??=
                          FormFieldController<String>(null),
                      options: List<String>.from(
                          categoryDropdownEventCategoriesRowList
                              .map((e) => e.id)
                              .withoutNulls
                              .toList()),
                      optionLabels: categoryDropdownEventCategoriesRowList
                          .map((e) => e.categoryName)
                          .toList(),
                      onChanged: (val) => safeSetState(
                          () => _model.categoryDropdownValue = val),
                      textStyle:
                          FlutterFlowTheme.of(context).bodyMedium.override(
                                font: GoogleFonts.inter(
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                                letterSpacing: 0.0,
                                fontWeight: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .fontWeight,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .bodyMedium
                                    .fontStyle,
                              ),
                      hintText: 'Category',
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: FlutterFlowTheme.of(context).secondaryText,
                        size: 24.0,
                      ),
                      fillColor:
                          FlutterFlowTheme.of(context).secondaryBackground,
                      elevation: 2.0,
                      borderColor: FlutterFlowTheme.of(context).alternate,
                      borderWidth: 1.0,
                      borderRadius: 8.0,
                      margin:
                          EdgeInsetsDirectional.fromSTEB(12.0, 0.0, 12.0, 0.0),
                      hidesUnderline: true,
                      isOverButton: false,
                      isSearchable: false,
                      isMultiSelect: false,
                      labelText: 'Category',
                      labelTextStyle: TextStyle(),
                    );
                  },
                ),
                Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
                  crossAxisAlignment:
                      (FFCrossAxisAlignment.center).flutterValue,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      flex: 1,
                      child: FutureBuilder<List<EventRacesRow>>(
                        future: EventRacesTable().queryRows(
                          queryFn: (q) => q
                              .eqOrNull(
                                'event_id',
                                widget.eventID,
                              )
                              .eqOrNull(
                                'category_id',
                                _model.categoryDropdownValue,
                              )
                              .order('race_order', ascending: true),
                        ),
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
                          List<EventRacesRow> raceDropdownEventRacesRowList =
                              snapshot.data!;

                          return FlutterFlowDropDown<String>(
                            controller: _model.raceDropdownValueController ??=
                                FormFieldController<String>(null),
                            options: List<String>.from(
                                raceDropdownEventRacesRowList
                                    .map((e) => e.id)
                                    .withoutNulls
                                    .toList()),
                            optionLabels: raceDropdownEventRacesRowList
                                .map((e) => e.raceName)
                                .toList(),
                            onChanged: (val) async {
                              safeSetState(
                                  () => _model.raceDropdownValue = val);
                              _model.raceSelected = true;
                              safeSetState(() {});
                            },
                            textStyle: FlutterFlowTheme.of(context)
                                .bodyMedium
                                .override(
                                  font: GoogleFonts.inter(
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                            hintText: 'Race',
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: FlutterFlowTheme.of(context).secondaryText,
                              size: 24.0,
                            ),
                            fillColor: FlutterFlowTheme.of(context)
                                .secondaryBackground,
                            elevation: 2.0,
                            borderColor: FlutterFlowTheme.of(context).alternate,
                            borderWidth: 1.0,
                            borderRadius: 8.0,
                            margin: EdgeInsetsDirectional.fromSTEB(
                                12.0, 0.0, 12.0, 0.0),
                            hidesUnderline: true,
                            isOverButton: false,
                            isSearchable: false,
                            isMultiSelect: false,
                            labelText: 'Race',
                            labelTextStyle: TextStyle(),
                          );
                        },
                      ),
                    ),
                    FFButtonWidget(
                      onPressed: () async {
                        if (!_model.raceSelected!) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Select a category and race first',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                        } else {
                          _model.drivers = [];
                          safeSetState(() {});
                          _model.weighDrivers =
                              await RaceResultsTable().queryRows(
                            queryFn: (q) => q
                                .eqOrNull(
                                  'race_id',
                                  _model.raceDropdownValue,
                                )
                                .order('entry_number', ascending: true),
                          );
                          _model.drivers = _model.weighDrivers!
                              .toList()
                              .cast<RaceResultsRow>();
                          safeSetState(() {});
                        }

                        safeSetState(() {});
                      },
                      text: 'Go',
                      options: FFButtonOptions(
                        width: 72.0,
                        height: 44.0,
                        padding:
                            EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
                        iconPadding:
                            EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
                        color: FlutterFlowTheme.of(context).primary,
                        textStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                        ),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                  ].divide(SizedBox(width: 12.0)),
                ),
                Expanded(
                  flex: 1,
                  child: Builder(
                    builder: (context) {
                      final driver = _model.drivers.toList();

                      return ListView.separated(
                        padding: EdgeInsets.zero,
                        primary: false,
                        scrollDirection: Axis.vertical,
                        itemCount: driver.length,
                        separatorBuilder: (_, __) => SizedBox(height: 10.0),
                        itemBuilder: (context, driverIndex) {
                          final driverItem = driver[driverIndex];
                          return wrapWithModel(
                            model: _model.driverWeightRowModels.getModel(
                              driverIndex.toString(),
                              driverIndex,
                            ),
                            updateCallback: () => safeSetState(() {}),
                            child: DriverWeightRowWidget(
                              key: Key(
                                'Keycie_${driverIndex.toString()}',
                              ),
                              driverName: driverItem.driverName,
                              entryNumber: driverItem.entryNumber,
                              measuredWeight: driverItem.measuredWeight,
                              minimumWeight: driverItem.minimumWeight,
                              resultId: driverItem.resultId,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ].divide(SizedBox(height: 12.0)),
            ),
          ),
        ),
      ),
    );
  }
}
