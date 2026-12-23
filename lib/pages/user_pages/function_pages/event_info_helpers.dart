import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_error_state.dart';
import '/components/app_message.dart';
import '/components/app_skeleton.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

// Shared rules + small widgets for the event info pages (PG 11): event
// details, schedule, regulations, notice board, entry list, results, track
// info, live timing, live streaming.

/// Shown for an empty / missing value (never a made-up placeholder).
const String kMissingValue = '-';

/// True when [id] can be used as a query filter. A null id must never reach
/// `eqOrNull` (it drops the filter and returns other events' rows).
bool hasEventInfoId(String? id) => id != null && id.trim().isNotEmpty;

/// [value] or '-' when it is null or blank.
String valueOrDash(String? value) =>
    value == null || value.trim().isEmpty ? kMissingValue : value;

/// A link that can be opened: not null/blank and not the 'NA' marker.
bool isUsableLink(String? link) {
  final l = link?.trim() ?? '';
  return l.isNotEmpty && l.toUpperCase() != 'NA';
}

// ---- Texts -----------------------------------------------------------------

const String kEventInfoMissingTitle = 'Not Available';
const String kEventInfoMissingMessage =
    'This information could not be opened. Please go back and try again.';

const String kScheduleEmptyTitle = 'No Schedule Yet';
const String kScheduleEmptyMessage = 'Schedule yet to be released.';
const String kScheduleDocMissingMessage =
    'This schedule document is not available yet.';

const String kEntryListEmptyTitle = 'No Entries Yet';
const String kEntryListEmptyMessage = 'Entry list not yet published.';

const String kNoticesEmptyTitle = 'No Notices Yet';
const String kNoticesEmptyMessage =
    'Official notices for this event will appear here.';

const String kRegulationsEmptyTitle = 'No Regulations Yet';
const String kRegulationsEmptyMessage =
    'Regulations for this championship will appear here.';

const String kTrackMissingTitle = 'No Track Details';
const String kTrackMissingMessage =
    'Track details are not available for this event yet.';

/// The Live Timing button on View Details (event details) is hidden: no
/// permission to show the timing providers' websites there (user 2026-12-23).
/// Race Day keeps its Live Timing button. Set true to show it again.
const bool kShowLiveTimingInEventDetails = false;

const String kLiveTimingMissingTitle = 'Live Timing Not Available';
const String kLiveTimingMissingMessage =
    'Live timing is not available for this event yet.';

const String kStreamMissingTitle = 'No Live Stream';
const String kStreamMissingMessage = 'Live stream not available yet.';
const String kChannelMissingMessage =
    'The YouTube channel is not available for this event yet.';
const String kLinkOpenFailedMessage =
    'The link could not be opened. Please try again later.';

// ---- Results (E2, E3) --------------------------------------------------------

const String kResultsChooseTitle = 'Choose a Race';
const String kResultsChooseMessage =
    'Choose a category and a race to see the results.';
const String kResultsNoneTitle = 'Results Not Published';
/// User 2026-12-06: `events.results_published` is not used — any result rows
/// that exist are shown; a race without rows shows this message (E3).
const String kResultsNoneMessage = 'Results are yet to be published.';
const String kResultsPickCategoryMessage = 'Please choose a category.';
const String kResultsPickRaceMessage = 'Please choose a race.';
const String kResultsRaceNotFoundMessage =
    'This race could not be found. Please choose it again.';
const String kResultsLoadFailedMessage =
    'Results could not be loaded. Please try again.';


/// E2: message to show instead of running the results search, or null when
/// both a category and a race are picked.
String? resultsSearchBlockMessage({String? categoryId, String? raceName}) {
  if (!hasEventInfoId(categoryId)) {
    return kResultsPickCategoryMessage;
  }
  if (raceName == null || raceName.trim().isEmpty) {
    return kResultsPickRaceMessage;
  }
  return null;
}

// ---- Entry list (E15) ------------------------------------------------------

/// Registration status shown on the public entry list.
const String kEntryListStatus = 'approved';

/// E15: approved entries only, sorted by entry number (lowest first); entries
/// without a number go last, in their original order.
List<EventRegistrationsRow> entryListRows(List<EventRegistrationsRow> rows) {
  final approved = [
    for (final r in rows)
      if (r.status == kEntryListStatus) r,
  ];
  final indexed = approved.asMap().entries.toList();
  indexed.sort((a, b) {
    final na = a.value.entryNumber;
    final nb = b.value.entryNumber;
    if (na == null && nb == null) return a.key.compareTo(b.key);
    if (na == null) return 1;
    if (nb == null) return -1;
    final c = na.compareTo(nb);
    return c != 0 ? c : a.key.compareTo(b.key);
  });
  return [for (final e in indexed) e.value];
}

/// Driver ids to look up in one `app_users` query (no duplicates, no blanks).
List<String> entryDriverIds(List<EventRegistrationsRow> rows) => {
      for (final r in rows)
        if (r.driverId.trim().isNotEmpty) r.driverId,
    }.toList();

// ---- Widgets ---------------------------------------------------------------

/// The pages' existing loading indicator.
/// With [skeleton] (list pages: results) it shows the shared list skeleton;
/// otherwise the spinner.
class EventInfoLoading extends StatelessWidget {
  const EventInfoLoading({super.key, this.skeleton = true});

  final bool skeleton;

  @override
  Widget build(BuildContext context) => skeleton
      ? const AppSkeletonList()
      : Center(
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

/// A centred, scrollable body for an empty or error card.
class EventInfoMessageBody extends StatelessWidget {
  const EventInfoMessageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(child: child),
      );
}

/// Empty card for a missing id (E1).
class EventInfoMissingState extends StatelessWidget {
  const EventInfoMissingState({super.key});

  @override
  Widget build(BuildContext context) => const AppEmptyState(
        icon: Icons.info_outline_rounded,
        title: kEventInfoMissingTitle,
        message: kEventInfoMissingMessage,
      );
}

/// Load-error card with Retry (E6).
class EventInfoErrorState extends StatelessWidget {
  const EventInfoErrorState({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppErrorState(onRetry: onRetry);
}

/// Opens [url] when it is usable; otherwise, or when opening fails, shows
/// [missingMessage] / a styled error instead of throwing.
Future<void> launchEventInfoLink(
  BuildContext context,
  String? url, {
  required String missingMessage,
}) async {
  if (!isUsableLink(url)) {
    showAppMessage(context, missingMessage, type: AppMessageType.info);
    return;
  }
  try {
    await launchURL(url!.trim());
  } catch (_) {
    if (context.mounted) {
      showAppMessage(context, kLinkOpenFailedMessage);
    }
  }
}
