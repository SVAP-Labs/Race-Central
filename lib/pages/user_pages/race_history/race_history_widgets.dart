import '/backend/supabase/driver_race_history.dart';
import '/components/app_message.dart';
import '/components/status_chip.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/pages/user_pages/registration_form_helpers.dart' show eventAccent;
import 'package:flutter/material.dart';
import 'race_history_page/race_history_page_widget.dart';

// HI1 (2026-12-13): shared pieces of the race history list and the past
// event page. Read-only: nothing here opens a registration form.

/// Page titles / texts.
const String kRaceHistoryTitle = 'Past Races';
const String kPastEventTitle = 'Past Event';
const String kRaceHistoryEmptyTitle = 'No Past Races Yet';
const String kRaceHistoryEmptyMessage =
    'Races you took part in appear here once the event is over. Pull down to refresh.';
const String kPastRacesLinkText = 'Past races';
const String kSeePastRacesButtonText = 'See your past races';

/// 'Dec 1, 2026 - Dec 3, 2026' (same format as Race Day), '-' when missing.
String historyDateRange(DateTime? start, DateTime? end) {
  if (start == null && end == null) {
    return '-';
  }
  final s = start == null ? '-' : dateTimeFormat('yMMMd', start);
  final e = end == null ? '-' : dateTimeFormat('yMMMd', end);
  return '$s - $e';
}

/// A small icon + text line (dates, venue, team). The event colour is never
/// used for text or icons (JK yellow is unreadable on white).
class HistoryInfoLine extends StatelessWidget {
  const HistoryInfoLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Row(
      children: [
        Icon(icon, size: 16.0, color: theme.accent2),
        const SizedBox(width: 8.0),
        Expanded(
          child: Text(
            text,
            style: theme.bodyMedium.override(
              color: theme.secondaryText,
              letterSpacing: 0.0,
            ),
          ),
        ),
      ],
    );
  }
}

/// The driver's results as chips ('R1 P3 · 15 pts', 'R2 DNF'), or the muted
/// "Results not published" text when there are none.
class HistoryResultsView extends StatelessWidget {
  const HistoryResultsView({super.key, required this.results});

  final List<HistoryRaceResult> results;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    if (results.isEmpty) {
      return Text(
        kResultsNotPublishedText,
        style: theme.bodySmall.override(
          color: theme.secondaryText,
          fontStyle: FontStyle.italic,
          letterSpacing: 0.0,
        ),
      );
    }
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: [
        for (final r in results)
          StatusChip(
            type: r.finished ? AppMessageType.success : AppMessageType.info,
            icon: r.finished
                ? Icons.emoji_events_rounded
                : Icons.outlined_flag_rounded,
            label: r.text,
          ),
      ],
    );
  }
}

/// Category, number and (when set) team of the entry.
class HistoryEntryDetails extends StatelessWidget {
  const HistoryEntryDetails({super.key, required this.entry});

  final RaceHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final team = historyTeamName(entry.registration.teamName);
    final category = entry.registration.category?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(Icons.category, size: 16.0, color: theme.accent2),
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                category.isEmpty ? '-' : category,
                style: theme.titleSmall.override(
                  color: theme.primaryText,
                  letterSpacing: 0.0,
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Text(
              'No. ${historyEntryNumberText(entry.registration.entryNumber)}',
              style: theme.titleSmall.override(
                color: theme.tertiary,
                letterSpacing: 0.0,
              ),
            ),
          ],
        ),
        if (team != null) ...[
          const SizedBox(height: 4.0),
          HistoryInfoLine(icon: Icons.groups_rounded, text: team),
        ],
      ],
    );
  }
}

/// One past entry on the history list. Tapping it opens the read-only past
/// event page ([onTap]).
class RaceHistoryCard extends StatelessWidget {
  const RaceHistoryCard({super.key, required this.entry, required this.onTap});

  final RaceHistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final event = entry.event;
    final championship = entry.championship?.chshipName?.trim() ?? '';
    return Material(
      color: theme.secondaryBackground,
      borderRadius: BorderRadius.circular(12.0),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: theme.alternate),
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(21.0, 16.0, 16.0, 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            valueOrDefault<String>(event.eventName, '-'),
                            style: theme.titleMedium.override(
                              color: theme.primaryText,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.0,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: theme.secondaryText,
                        ),
                      ],
                    ),
                    if (championship.isNotEmpty) ...[
                      const SizedBox(height: 2.0),
                      Text(
                        championship,
                        style: theme.bodySmall.override(
                          color: theme.secondaryText,
                          letterSpacing: 0.0,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8.0),
                    HistoryInfoLine(
                      icon: Icons.calendar_today,
                      text: historyDateRange(
                          event.eventStartDate, event.eventEndDate),
                    ),
                    const SizedBox(height: 4.0),
                    HistoryInfoLine(
                      icon: Icons.location_on,
                      text: valueOrDefault<String>(
                          event.raceEventLocation?.trim(), '-'),
                    ),
                    const SizedBox(height: 8.0),
                    HistoryEntryDetails(entry: entry),
                    const SizedBox(height: 12.0),
                    HistoryResultsView(results: entry.results),
                  ],
                ),
              ),
              // Event colour as accent only (left stripe), never as text.
              Positioned(
                left: 0.0,
                top: 0.0,
                bottom: 0.0,
                width: 5.0,
                child: ColoredBox(
                  color: eventAccent(context, event.eventPColour),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Season header above a season's cards.
class RaceHistorySeasonHeader extends StatelessWidget {
  const RaceHistorySeasonHeader({super.key, required this.season});

  final String season;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4.0, 8.0, 4.0, 8.0),
      child: Text(
        season == '-' ? 'Season -' : 'Season $season',
        style: theme.titleMedium.override(
          color: theme.tertiary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.0,
        ),
      ),
    );
  }
}

// ---- Race Day entry points ---------------------------------------------------

/// Opens the race history list (Race Day is the only entry point).
void openRaceHistory(BuildContext context) =>
    context.pushNamed(RaceHistoryPageWidget.routeName);

/// "Past races" text link for the Race Day header (shown whether or not the
/// driver has current races).
///
/// Icon + label on roomy screens; icon-only (with tooltip and semantic label)
/// on narrow phones or large text scales so it never crowds the title.
class PastRacesLink extends StatelessWidget {
  const PastRacesLink({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final media = MediaQuery.of(context);
    final compact =
        media.size.width < 400.0 || media.textScaler.scale(14.0) > 16.5;
    final Widget button = compact
        ? IconButton(
            onPressed: () => openRaceHistory(context),
            tooltip: kPastRacesLinkText,
            constraints: const BoxConstraints(minWidth: 48.0, minHeight: 48.0),
            icon:
                Icon(Icons.history_rounded, size: 24.0, color: theme.tertiary),
          )
        : TextButton.icon(
            onPressed: () => openRaceHistory(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(48.0, 48.0),
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
            ),
            icon:
                Icon(Icons.history_rounded, size: 20.0, color: theme.tertiary),
            label: Text(
              kPastRacesLinkText,
              style: theme.bodyMedium.override(
                color: theme.tertiary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.0,
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: button,
    );
  }
}

/// Event-info tile of the past event page. Same look as Race Day's tiles
/// (white, `alternate` border, radius 8, `titleSmall` 14, 18 icon) but 48dp
/// high so it is a proper touch target.
class PastEventTile extends StatelessWidget {
  const PastEventTile({
    super.key,
    required this.text,
    required this.icon,
    required this.onPressed,
  });

  final String text;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return FFButtonWidget(
      onPressed: onPressed,
      text: text,
      icon: Icon(icon, size: 18.0),
      options: FFButtonOptions(
        width: double.infinity,
        height: 48.0,
        padding: const EdgeInsetsDirectional.fromSTEB(12.0, 0.0, 12.0, 0.0),
        iconColor: theme.primaryText,
        color: theme.secondaryBackground,
        textStyle: theme.titleSmall.override(
          color: theme.primaryText,
          fontSize: 14.0,
          letterSpacing: 0.0,
        ),
        elevation: 0.0,
        borderSide: BorderSide(color: theme.alternate),
        borderRadius: BorderRadius.circular(8.0),
        hoverColor: theme.alternate,
        hoverBorderSide: BorderSide(color: theme.tertiary),
      ),
    );
  }
}

/// "See your past races" button under Race Day's "No race yet" card.
class SeePastRacesButton extends StatelessWidget {
  const SeePastRacesButton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: FFButtonWidget(
        onPressed: () => openRaceHistory(context),
        text: kSeePastRacesButtonText,
        icon: const Icon(Icons.history_rounded, size: 20.0),
        options: FFButtonOptions(
          height: 48.0,
          padding: const EdgeInsetsDirectional.fromSTEB(24.0, 0.0, 24.0, 0.0),
          iconColor: theme.primaryText,
          color: theme.secondaryBackground,
          textStyle: theme.titleSmall.override(
            color: theme.primaryText,
            letterSpacing: 0.0,
          ),
          elevation: 0.0,
          borderSide: BorderSide(color: theme.alternate),
          borderRadius: BorderRadius.circular(12.0),
        ),
      ),
    );
  }
}
