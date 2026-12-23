import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_page.dart';
import '/flutter_flow/app_motion.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/pages/user_pages/function_pages/entry_list/entry_card/entry_card_widget.dart';
import 'package:flutter/material.dart';
import 'of_entry_list_page_model.dart';
export 'of_entry_list_page_model.dart';

/// Create a Page of Entry List for Drivers for a Racing event , It shall the
/// details of Competition Number , Name and Team Name .
///
/// In the top there shall be option for choosing the category and . The
/// number of category will be differing between event to event so it shall be
/// dynamic
class OfEntryListPageWidget extends StatefulWidget {
  const OfEntryListPageWidget({
    super.key,
    required this.eventID,
    required this.eventName,
    required this.category,
  });

  final String? eventID;
  final String? eventName;
  final String? category;

  static String routeName = 'OfEntryListPage';
  static String routePath = '/EntryList';

  @override
  State<OfEntryListPageWidget> createState() => _OfEntryListPageWidgetState();
}

class _OfEntryListPageWidgetState extends State<OfEntryListPageWidget> {
  late OfEntryListPageModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => OfEntryListPageModel());
    if (hasEventInfoId(widget.eventID) && hasEventInfoId(widget.category)) {
      _entriesFuture = _loadEntries();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Approved entries (sorted) + driver names, loaded once (E7); replaced by Retry.
  Future<List<EventRegistrationsRow>>? _entriesFuture;

  /// Driver name per `app_users.id`, filled by [_loadEntries].
  Map<String, String?> _driverNames = {};

  Future<List<EventRegistrationsRow>> _loadEntries() async {
    // E15: approved entries of this event + category, sorted by number.
    final rows = await EventRegistrationsTable().queryRows(
      queryFn: (q) => q
          .eq(
            'status',
            kEntryListStatus,
          )
          .eq(
            'event_id',
            widget.eventID!,
          )
          .eq(
            'category',
            widget.category!,
          ),
    );
    final entries = entryListRows(rows);
    // E7: all driver names in one query (was one query per card).
    final ids = entryDriverIds(entries);
    final users = ids.isEmpty
        ? <AppUsersRow>[]
        : await AppUsersTable().queryRows(
            queryFn: (q) => q.inFilter('id', ids),
          );
    _driverNames = {
      for (final u in users)
        if (u.id != null) u.id!: u.name,
    };
    return entries;
  }

  static const String _title = 'Entry List';

  @override
  Widget build(BuildContext context) {
    final subtitle = valueOrDefault<String>(widget.eventName, '-');
    // E1: no id -> no query (a null id would drop the filter).
    if (_entriesFuture == null) {
      return AppPage.message(
        title: _title,
        subtitle: subtitle,
        message: const EventInfoMissingState(),
      );
    }
    return FutureBuilder<List<EventRegistrationsRow>>(
      future: _entriesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            subtitle: subtitle,
            message: EventInfoErrorState(
              onRetry: () =>
                  safeSetState(() => _entriesFuture = _loadEntries()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return AppPage.loading(
            title: _title,
            subtitle: subtitle,
            skeleton: const EventInfoLoading(),
          );
        }
        final entryList = snapshot.data!.toList();

        return AppPage(
          title: _title,
          subtitle: subtitle,
          children: [
            AppInfoCard(
              icon: Icons.groups_rounded,
              title: valueOrDefault<String>(widget.category, '-'),
              detail: 'Confirmed Drivers',
            ),
            if (entryList.isEmpty)
              const AppEmptyState(
                icon: Icons.people_rounded,
                title: kEntryListEmptyTitle,
                message: kEntryListEmptyMessage,
              )
            else
              AppCard(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < entryList.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0.0 : 8.0),
                        child: EntryCardWidget(
                          key: Key('Keyo6a_${i}_of_${entryList.length}'),
                          compNumber: entryList[i].entryNumber?.toString(),
                          name: _driverNames[entryList[i].driverId],
                          teamName: entryList[i].teamName,
                        ).listEntrance(context, i),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
