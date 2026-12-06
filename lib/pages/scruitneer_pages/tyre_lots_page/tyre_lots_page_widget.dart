// TA1: scrutineer Tyres page for one event (karting events only, see
// kTyreLotEventTypes). Tabs: Register | Assign | Check | Lots, plus a quick
// "Scan to check" button that opens the camera at once.

import 'dart:async';

import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'tyre_lots_data.dart';
import 'tyre_lots_helpers.dart';
import 'tyre_lots_page_model.dart';
import 'tyre_lots_tabs.dart';
import 'tyre_scan_dialog.dart';
export 'tyre_lots_page_model.dart';

class TyreLotsPageWidget extends StatefulWidget {
  const TyreLotsPageWidget({
    super.key,
    required this.eventID,
    this.eventName,
  });

  final String? eventID;
  final String? eventName;

  static String routeName = 'TyreLotsPage';
  static String routePath = '/tyreLots';

  @override
  State<TyreLotsPageWidget> createState() => _TyreLotsPageWidgetState();
}

class _TyreLotsPageWidgetState extends State<TyreLotsPageWidget>
    with SingleTickerProviderStateMixin {
  late TyreLotsPageModel _model;
  late TabController _tabController;
  final scaffoldKey = GlobalKey<ScaffoldState>();

  TyreLotsStore get _store => _model.store!;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => TyreLotsPageModel());
    _model.store ??= TyreLotsStore(widget.eventID?.trim() ?? '');
    _tabController = TabController(length: 4, vsync: this);
    if (_store.hasEvent) {
      _store.load();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final ok = await _store.load();
    if (!ok && mounted && _store.loadedOnce) {
      showAppMessage(context, kAppErrorMessage);
    }
  }

  Future<void> _openQuickScan() async {
    // Fresh lots first, so a tyre registered a minute ago is found.
    if (!_store.loading) {
      unawaited(_store.load());
    }
    await showTyreScanDialog(
      context,
      title: 'Scan to check',
      hint: 'Scan a tyre to see its lot, category, comp no and driver.',
      showGunField: true,
      keepHistory: true,
      onCode: (code) => quickScanFeedback(describeScannedTyre(
        lots: _store.lots,
        entries: _store.entries,
        barcode: code,
      )),
    );
  }

  String get _title {
    final name = widget.eventName?.trim() ?? '';
    return name.isEmpty ? 'Tyres' : 'Tyres · $name';
  }

  PreferredSizeWidget _buildAppBar({bool withTabs = false}) {
    final theme = FlutterFlowTheme.of(context);
    return AppBar(
      backgroundColor: theme.secondaryBackground,
      automaticallyImplyLeading: false,
      leading: IconButton(
        tooltip: 'Back',
        icon: Icon(Icons.arrow_back, color: theme.primaryText, size: 24.0),
        onPressed: () => context.safePop(),
      ),
      title: Text(
        _title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.headlineMedium.override(
          fontSize: 20.0,
          letterSpacing: 0.0,
        ),
      ),
      actions: [
        if (_store.hasEvent)
          IconButton(
            tooltip: 'Reload',
            icon: Icon(Icons.refresh_rounded, color: theme.tertiary),
            onPressed: _store.loading ? null : _reload,
          ),
      ],
      centerTitle: true,
      elevation: 2.0,
      bottom: withTabs
          ? TabBar(
              controller: _tabController,
              isScrollable: false,
              labelColor: theme.tertiary,
              unselectedLabelColor: theme.secondaryText,
              indicatorColor: theme.primary,
              indicatorWeight: 3.0,
              labelStyle: theme.titleSmall.override(letterSpacing: 0.0),
              unselectedLabelStyle:
                  theme.bodyMedium.override(letterSpacing: 0.0),
              tabs: const [
                Tab(text: 'Register'),
                Tab(text: 'Assign'),
                Tab(text: 'Check'),
                Tab(text: 'Lots'),
              ],
            )
          : null,
    );
  }

  Widget _statusScaffold(Widget child) => Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: _buildAppBar(),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Center(child: child),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (!_store.hasEvent) {
      return _statusScaffold(const AppEmptyState(
        icon: Icons.info_outline_rounded,
        title: 'No Event',
        message: 'Open the Tyres page from an event card.',
      ));
    }
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        if (!_store.loadedOnce) {
          if (_store.loading || !_store.loadFailed) {
            return _statusScaffold(Padding(
              padding: const EdgeInsets.only(top: 48.0),
              child: SpinKitWave(color: theme.primary, size: 40.0),
            ));
          }
          return _statusScaffold(AppErrorState(onRetry: _reload));
        }
        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: theme.primaryBackground,
            appBar: _buildAppBar(withTabs: true),
            floatingActionButton: FloatingActionButton.extended(
              heroTag: null,
              onPressed: _openQuickScan,
              backgroundColor: theme.primary,
              foregroundColor: theme.primaryText,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: Text(
                'Scan to check',
                style: theme.titleSmall.override(
                  color: theme.primaryText,
                  letterSpacing: 0.0,
                ),
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  if (_store.loading)
                    LinearProgressIndicator(
                      minHeight: 2.0,
                      color: theme.tertiary,
                      backgroundColor: theme.alternate,
                    ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        TyreRegisterTab(store: _store),
                        TyreAssignTab(store: _store),
                        TyreCheckTab(store: _store),
                        TyreLotsListTab(store: _store),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
