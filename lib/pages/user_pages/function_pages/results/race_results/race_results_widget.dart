import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/flutter_flow/app_motion.dart';
import '/components/app_message.dart';
import '/components/app_page.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/flutter_flow/form_field_controller.dart';
import '/pages/user_pages/function_pages/results/result_row/result_row_widget.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'race_results_model.dart';
export 'race_results_model.dart';

/// Create a page which display the Race results .
///
/// The page shall have a drop down for Category , Race and a go button .
class RaceResultsWidget extends StatefulWidget {
  const RaceResultsWidget({
    super.key,
    required this.eventID,
  });

  final String? eventID;

  static String routeName = 'raceResults';
  static String routePath = '/raceResults';

  @override
  State<RaceResultsWidget> createState() => _RaceResultsWidgetState();
}

class _RaceResultsWidgetState extends State<RaceResultsWidget> {
  late RaceResultsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  /// Event row for the E3 "results published" gate, loaded once (E7).
  Future<List<EventsRow>>? _eventFuture;

  /// Categories of the event; created once results are published.
  Future<List<EventCategoriesRow>>? _categoriesFuture;

  /// Races of [_racesCategory]; replaced when the category changes.
  Future<List<EventRacesRow>>? _racesFuture;
  String? _racesCategory;

  /// True after a search ran (picks the empty-list text).
  bool _searched = false;
  bool _searching = false;

  Future<List<EventsRow>> _loadEvent() => EventsTable().queryRows(
        queryFn: (q) => q.eq(
          'event_uid',
          widget.eventID!,
        ),
        limit: 1,
      );

  Future<List<EventCategoriesRow>> _loadCategories() =>
      EventCategoriesTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventID!,
            )
            .order('category_order', ascending: true),
      );

  Future<List<EventRacesRow>> _racesFor(String categoryId) {
    if (_racesFuture == null || _racesCategory != categoryId) {
      _racesCategory = categoryId;
      _racesFuture = EventRacesTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventID!,
            )
            .eq(
              'category_id',
              categoryId,
            ),
      );
    }
    return _racesFuture!;
  }

  void _retryAll() => safeSetState(() {
        _eventFuture = _loadEvent();
        _categoriesFuture = null;
        _racesFuture = null;
      });

  /// E2: runs the results search only for a picked category + race; never
  /// queries with a dropped filter.
  Future<void> _searchResults() async {
    if (_searching) {
      return;
    }
    final block = resultsSearchBlockMessage(
      categoryId: _model.categoryDropdownValue,
      raceName: _model.raceDropdownValue,
    );
    if (block != null) {
      showAppMessage(context, block, type: AppMessageType.info);
      return;
    }
    _searching = true;
    try {
      _model.quereidRaceID = await EventRacesTable().queryRows(
        queryFn: (q) => q
            .eq(
              'event_id',
              widget.eventID!,
            )
            .eq(
              'category_id',
              _model.categoryDropdownValue!,
            )
            .eq(
              'race_name',
              _model.raceDropdownValue!,
            ),
      );
      final raceId = _model.quereidRaceID?.firstOrNull?.id;
      if (raceId == null) {
        _model.fetchedResults = [];
        _model.psResultsFetchec = [];
        _searched = true;
        safeSetState(() {});
        if (mounted) {
          showAppMessage(context, kResultsRaceNotFoundMessage,
              type: AppMessageType.info);
        }
        return;
      }
      _model.fetchedResults = await RaceResultsTable().queryRows(
        queryFn: (q) => q
            .eq(
              'race_id',
              raceId,
            )
            .order('finish_position', ascending: true),
      );
      _model.psResultsFetchec =
          _model.fetchedResults!.toList().cast<RaceResultsRow>();
      _searched = true;
      safeSetState(() {});
    } catch (_) {
      if (mounted) {
        showAppMessage(context, kResultsLoadFailedMessage);
      }
    } finally {
      _searching = false;
    }
  }

  static const String _title = 'Race Results';

  /// E1 + E3 + E6: missing id / load error / unpublished results replace
  /// the whole search area; [content] only when the event loaded.
  Widget _gate(Widget Function() content) {
    if (_eventFuture == null) {
      return const AppPage.message(
        title: _title,
        message: EventInfoMissingState(),
      );
    }
    return FutureBuilder<List<EventsRow>>(
      future: _eventFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            message: EventInfoErrorState(onRetry: _retryAll),
          );
        }
        if (!snapshot.hasData) {
          return const AppPage.loading(
            title: _title,
            skeleton: EventInfoLoading(),
          );
        }
        final event = snapshot.data!.firstOrNull;
        if (event == null) {
          return const AppPage.message(
            title: _title,
            message: EventInfoMissingState(),
          );
        }
        // User 2026-12-06: `results_published` is NOT used — whatever result
        // rows exist are shown; a race without rows says "yet to be published".
        _categoriesFuture ??= _loadCategories();
        return content();
      },
    );
  }

  /// Small Retry button for a dropdown whose options failed to load.
  Widget _dropdownRetry(VoidCallback onRetry) {
    final theme = FlutterFlowTheme.of(context);
    return Center(
      child: FFButtonWidget(
        onPressed: onRetry,
        text: 'Retry',
        icon: const Icon(Icons.refresh_rounded, size: 18.0),
        options: FFButtonOptions(
          height: 48.0,
          padding: const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
          iconColor: theme.primaryText,
          color: theme.secondaryBackground,
          textStyle: theme.titleSmall.override(
            font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
            color: theme.primaryText,
            letterSpacing: 0.0,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0.0,
          borderSide: BorderSide(color: theme.alternate),
          borderRadius: BorderRadius.circular(16.0),
        ),
      ),
    );
  }

  /// Dropdown placeholder while its options load.
  Widget _fieldSkeleton() => Container(
        height: 48.0,
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).alternate.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(16.0),
        ),
      );

  /// A category / race dropdown in the page's field look.
  Widget _dropdown({
    required FormFieldController<String> controller,
    required List<String> options,
    List<String>? optionLabels,
    required ValueChanged<String?> onChanged,
    required String label,
  }) {
    final theme = FlutterFlowTheme.of(context);
    return FlutterFlowDropDown<String>(
      controller: controller,
      options: options,
      optionLabels: optionLabels,
      onChanged: onChanged,
      width: double.infinity,
      height: 52.0,
      textStyle: theme.bodyMedium.override(
        font: GoogleFonts.inter(fontWeight: FontWeight.w500),
        color: theme.primaryText,
        letterSpacing: 0.0,
        fontWeight: FontWeight.w500,
      ),
      hintText: label,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        color: theme.secondaryText,
        size: 24.0,
      ),
      fillColor: theme.secondaryBackground,
      elevation: 2.0,
      borderColor: theme.alternate,
      borderWidth: 1.0,
      borderRadius: 16.0,
      margin: const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
      hidesUnderline: true,
      isOverButton: false,
      isSearchable: false,
      isMultiSelect: false,
      labelText: label,
      labelTextStyle: theme.labelMedium.override(
        font: GoogleFonts.inter(fontWeight: FontWeight.w500),
        color: theme.secondaryText,
        letterSpacing: 0.0,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _filters() {
    final theme = FlutterFlowTheme.of(context);
    final hasCategory = _model.categoryDropdownValue != null &&
        _model.categoryDropdownValue != '';
    return AppCard(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Official Classification *',
            style: theme.bodySmall.override(
              font: GoogleFonts.inter(fontWeight: FontWeight.w500),
              color: theme.secondaryText,
              letterSpacing: 0.0,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12.0),
          FutureBuilder<List<EventCategoriesRow>>(
            future: _categoriesFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _dropdownRetry(() =>
                    safeSetState(() => _categoriesFuture = _loadCategories()));
              }
              if (!snapshot.hasData) {
                return _fieldSkeleton();
              }
              final categories = snapshot.data!;

              return _dropdown(
                controller: _model.categoryDropdownValueController ??=
                    // E2: no category picked at start.
                    FormFieldController<String>(_model.categoryDropdownValue),
                options: List<String>.from(
                    categories.map((e) => e.id).withoutNulls.toList()),
                optionLabels: categories.map((e) => e.categoryName).toList(),
                onChanged: (val) => safeSetState(() {
                  if (val == _model.categoryDropdownValue) {
                    return;
                  }
                  _model.categoryDropdownValue = val;
                  // E2: a new category clears the race and the shown results.
                  _model.raceDropdownValue = null;
                  _model.raceDropdownValueController = null;
                  _model.psResultsFetchec = [];
                  _searched = false;
                }),
                label: 'Category',
              );
            },
          ),
          if (hasCategory) ...[
            const SizedBox(height: 12.0),
            FutureBuilder<List<EventRacesRow>>(
              // New dropdown per category, so the cleared race never lingers.
              key: ValueKey('races-${_model.categoryDropdownValue}'),
              future: _racesFor(_model.categoryDropdownValue!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _dropdownRetry(
                      () => safeSetState(() => _racesFuture = null));
                }
                if (!snapshot.hasData) {
                  return _fieldSkeleton();
                }
                final races = snapshot.data!;

                return _dropdown(
                  controller: _model.raceDropdownValueController ??=
                      FormFieldController<String>(null),
                  options: races.map((e) => e.raceName).toList(),
                  onChanged: (val) =>
                      safeSetState(() => _model.raceDropdownValue = val),
                  label: 'Race',
                );
              },
            ),
          ],
          const SizedBox(height: 16.0),
          FFButtonWidget(
            onPressed: _searchResults,
            text: 'View Results',
            icon: const Icon(Icons.content_paste_search_rounded, size: 22.0),
            options: FFButtonOptions(
              height: 52.0,
              padding:
                  const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
              iconColor: theme.primaryText,
              color: theme.primary,
              textStyle: theme.titleSmall.override(
                font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                color: theme.primaryText,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
              ),
              elevation: 0.0,
              borderRadius: BorderRadius.circular(16.0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _results() {
    final theme = FlutterFlowTheme.of(context);
    final drivers = _model.psResultsFetchec.toList();
    if (drivers.isEmpty) {
      return _searched
          ? const AppEmptyState(
              icon: Icons.emoji_events_outlined,
              title: kResultsNoneTitle,
              message: kResultsNoneMessage,
            )
          : const AppEmptyState(
              icon: Icons.content_paste_search_rounded,
              title: kResultsChooseTitle,
              message: kResultsChooseMessage,
            );
    }
    TextStyle caption() => theme.labelSmall.override(
          font: GoogleFonts.inter(fontWeight: FontWeight.w500),
          color: theme.secondaryText,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w500,
        );
    return AppCard(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12.0, 4.0, 12.0, 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('POS / DRIVER', style: caption()),
                Text('Comp. No', style: caption()),
              ],
            ),
          ),
          for (var i = 0; i < drivers.length; i++) ...[
            if (i > 0) const SizedBox(height: 6.0),
            ResultRowWidget(
              key: Key('Keysnj_${i}_of_${drivers.length}'),
              rank: drivers[i].finishPosition,
              isPodium: isPodiumPosition(drivers[i].finishPosition),
              driver: drivers[i].driverName,
              team: '-',
              compNo: drivers[i].entryNumber?.toString(),
            ).listEntrance(context, i),
          ],
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => RaceResultsModel());
    if (hasEventInfoId(widget.eventID)) {
      _eventFuture = _loadEvent();
    }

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
      child: _gate(() => AppPage(
            title: _title,
            children: [
              _filters(),
              _results(),
            ],
          )),
    );
  }
}

/// Gold podium styling only for finishing positions 1-3 (0, negative or
/// missing positions are never podium).
bool isPodiumPosition(int? position) =>
    position != null && position >= 1 && position <= 3;
