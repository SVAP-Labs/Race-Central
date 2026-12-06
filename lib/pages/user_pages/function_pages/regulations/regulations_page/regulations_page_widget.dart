import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/pages/user_pages/function_pages/as_a_pdf/as_a_pdf_widget.dart';
import '/pages/user_pages/function_pages/session_tile/session_tile_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webviewx_plus/webviewx_plus.dart';
import 'regulations_page_model.dart';
export 'regulations_page_model.dart';

/// Create a Page with list of tiles .
///
/// In the top it shall pass argument and dis play the name .
class RegulationsPageWidget extends StatefulWidget {
  const RegulationsPageWidget({
    super.key,
    required this.championshipId,
  });

  final String? championshipId;

  static String routeName = 'regulationsPage';
  static String routePath = '/Regulations';

  @override
  State<RegulationsPageWidget> createState() => _RegulationsPageWidgetState();
}

class _RegulationsPageWidgetState extends State<RegulationsPageWidget> {
  late RegulationsPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => RegulationsPageModel());
    if (hasEventInfoId(widget.championshipId)) {
      _regulationsFuture = _loadRegulations();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Championship regulations, loaded once (E7); replaced by Retry.
  Future<List<YenRegulationsRow>>? _regulationsFuture;

  Future<List<YenRegulationsRow>> _loadRegulations() => YenRegulationsTable().queryRows(
        queryFn: (q) => q
            .eq(
              'chship_ref_id',
              widget.championshipId!,
            )
            .order('docu_order', ascending: true),
      );

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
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
      title: Text(
        'Regulations',
        style: FlutterFlowTheme.of(context).bodyMedium.override(
              font: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontStyle:
                    FlutterFlowTheme.of(context).bodyMedium.fontStyle,
              ),
              fontSize: 20.0,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w600,
              fontStyle:
                  FlutterFlowTheme.of(context).bodyMedium.fontStyle,
            ),
      ),
      actions: [],
      centerTitle: true,
      elevation: 10.0,
    );
  }

  Widget _statusScaffold(Widget child) => Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
        appBar: _buildAppBar(),
        body: SafeArea(child: EventInfoMessageBody(child: child)),
      );

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
    if (_regulationsFuture == null) {
      return _statusScaffold(const EventInfoMissingState());
    }
    return FutureBuilder<List<YenRegulationsRow>>(
      future: _regulationsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _statusScaffold(EventInfoErrorState(
            onRetry: () => safeSetState(() => _regulationsFuture = _loadRegulations()),
          ));
        }
        // Customize what your widget looks like when it's loading.
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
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
        List<YenRegulationsRow> regulationsPageYenRegulationsRowList =
            snapshot.data!;

        return GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
            appBar: _buildAppBar(),
            body: Column(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 1,
                  child: Container(
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.all(24.0),
                            child: Container(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    'Sporting and Technical Regulations',
                                    style: FlutterFlowTheme.of(context)
                                        .titleSmall
                                        .override(
                                          font: GoogleFonts.interTight(
                                            fontWeight: FontWeight.bold,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .titleSmall
                                                    .fontStyle,
                                          ),
                                          color: FlutterFlowTheme.of(context)
                                              .secondaryText,
                                          letterSpacing: 0.0,
                                          fontWeight: FontWeight.bold,
                                          fontStyle:
                                              FlutterFlowTheme.of(context)
                                                  .titleSmall
                                                  .fontStyle,
                                        ),
                                  ),
                                  Builder(
                                    builder: (context) {
                                      final listOfRegulations =
                                          regulationsPageYenRegulationsRowList
                                              .map((e) => e)
                                              .toList();
                                      if (listOfRegulations.isEmpty) {
                                        return const AppEmptyState(
                                          icon: Icons.menu_book_rounded,
                                          title: kRegulationsEmptyTitle,
                                          message: kRegulationsEmptyMessage,
                                        );
                                      }

                                      return ListView.separated(
                                        padding: EdgeInsets.zero,
                                        primary: false,
                                        shrinkWrap: true,
                                        scrollDirection: Axis.vertical,
                                        itemCount: listOfRegulations.length,
                                        separatorBuilder: (_, __) =>
                                            SizedBox(height: 15.0),
                                        itemBuilder:
                                            (context, listOfRegulationsIndex) {
                                          final listOfRegulationsItem =
                                              listOfRegulations[
                                                  listOfRegulationsIndex];
                                          return InkWell(
                                            splashColor: Colors.transparent,
                                            focusColor: Colors.transparent,
                                            hoverColor: Colors.transparent,
                                            highlightColor: Colors.transparent,
                                            onTap: () async {
                                              await showModalBottomSheet(
                                                isScrollControlled: true,
                                                backgroundColor:
                                                    Colors.transparent,
                                                isDismissible: false,
                                                enableDrag: false,
                                                context: context,
                                                builder: (context) {
                                                  return WebViewAware(
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        FocusScope.of(context)
                                                            .unfocus();
                                                        FocusManager.instance
                                                            .primaryFocus
                                                            ?.unfocus();
                                                      },
                                                      child: Padding(
                                                        padding: MediaQuery
                                                            .viewInsetsOf(
                                                                context),
                                                        child: Container(
                                                          height:
                                                              MediaQuery.sizeOf(
                                                                          context)
                                                                      .height *
                                                                  0.85,
                                                          child: AsAPdfWidget(
                                                            fileName:
                                                                listOfRegulationsItem
                                                                    .docuTitle,
                                                            fileUrl:
                                                                listOfRegulationsItem
                                                                    .decuLink,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ).then((value) =>
                                                  safeSetState(() {}));
                                            },
                                            child: SessionTileWidget(
                                              key: Key(
                                                  'Keyvpo_${listOfRegulationsIndex}_of_${listOfRegulations.length}'),
                                              accent:
                                                  FlutterFlowTheme.of(context)
                                                      .primary,
                                              icon: Icon(
                                                Icons.menu_book,
                                                color:
                                                    FlutterFlowTheme.of(context)
                                                        .primaryText,
                                                size: 24.0,
                                              ),
                                              title: listOfRegulationsItem
                                                  .docuTitle,
                                              disableSeondRow: true,
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                  Container(
                                    height: 24.0,
                                  ),
                                ].divide(SizedBox(height: 16.0)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
