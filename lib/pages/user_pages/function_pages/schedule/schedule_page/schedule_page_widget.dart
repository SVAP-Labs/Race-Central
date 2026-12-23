import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_message.dart';
import '/components/app_page.dart';
import '/flutter_flow/flutter_flow_pdf_viewer.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'schedule_page_model.dart';
export 'schedule_page_model.dart';

/// Schedule: the event name and, per published schedule row, its date and the
/// schedule PDF. Built on the shared [AppPage] template.
class SchedulePageWidget extends StatefulWidget {
  const SchedulePageWidget({
    super.key,
    required this.eventName,
    required this.eventID,
  });

  final String? eventName;
  final String? eventID;

  static String routeName = 'schedulePage';
  static String routePath = '/schedule';

  @override
  State<SchedulePageWidget> createState() => _SchedulePageWidgetState();
}

class _SchedulePageWidgetState extends State<SchedulePageWidget> {
  late SchedulePageModel _model;

  static const String _title = 'Schedule';

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SchedulePageModel());
    if (hasEventInfoId(widget.eventID)) {
      _scheduleFuture = _loadSchedule();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Published schedule rows, loaded once (E7); replaced by Retry.
  Future<List<PdfScheduleRow>>? _scheduleFuture;

  Future<List<PdfScheduleRow>> _loadSchedule() => PdfScheduleTable().queryRows(
        queryFn: (q) => q
            .eq(
              'eventID',
              widget.eventID!,
            )
            .eqOrNull(
              'isPublished',
              true,
            )
            .order('order'),
      );

  @override
  Widget build(BuildContext context) {
    // E1: no event id -> no query (a null id would drop the filter).
    if (_scheduleFuture == null) {
      return const AppPage.message(
        title: _title,
        message: EventInfoMissingState(),
      );
    }
    return FutureBuilder<List<PdfScheduleRow>>(
      future: _scheduleFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            message: EventInfoErrorState(
              onRetry: () =>
                  safeSetState(() => _scheduleFuture = _loadSchedule()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const AppPage.loading(
            title: _title,
            skeleton: EventInfoLoading(),
          );
        }
        final scheduleList = snapshot.data!.toList();

        return AppPage(
          title: _title,
          children: [
            AppInfoCard(
              icon: Icons.calendar_month_rounded,
              title: valueOrDefault<String>(
                widget.eventName,
                kMissingValue,
              ),
            ),
            if (scheduleList.isEmpty)
              const AppEmptyState(
                icon: Icons.event_note_rounded,
                title: kScheduleEmptyTitle,
                message: kScheduleEmptyMessage,
              )
            else
              for (final item in scheduleList) _ScheduleCard(row: item),
          ],
        );
      },
    );
  }
}

/// One schedule row: its date, then the PDF (or a tappable "not available").
class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.row});

  final PdfScheduleRow row;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    // E5: no date -> '-'.
    final date = row.eventDate != null
        ? dateTimeFormat("yMMMd", row.eventDate)
        : kMissingValue;
    final hasDoc = isUsableLink(row.scheduleLink);

    return AppCard(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.calendar_month_rounded,
                    size: 22.0, color: theme.tertiary),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    date,
                    style: theme.titleMedium.override(
                      font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                      color: theme.primaryText,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(14.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: theme.alternate),
                borderRadius: BorderRadius.circular(14.0),
              ),
              // E5: no link -> no PDF viewer; a tap explains why.
              child: hasDoc
                  ? LayoutBuilder(
                      builder: (context, constraints) => FlutterFlowPdfViewer(
                        networkPath: row.scheduleLink!.trim(),
                        width: constraints.maxWidth,
                        height: MediaQuery.sizeOf(context).height * 0.6,
                        horizontalScroll: false,
                      ),
                    )
                  : _DocMissingTile(),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocMissingTile extends StatelessWidget {
  void _showMissing(BuildContext context) => showAppMessage(
        context,
        kScheduleDocMissingMessage,
        type: AppMessageType.info,
      );

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Semantics(
      button: true,
      label: 'Document not available yet',
      excludeSemantics: true,
      onTap: () => _showMissing(context),
      // Material so the ripple shows above the white card fill.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16.0),
          onTap: () => _showMissing(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56.0),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(Icons.description_outlined,
                      color: theme.secondaryText, size: 24.0),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      'Document not available yet.',
                      style: theme.bodyMedium.override(
                        font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                        color: theme.secondaryText,
                        letterSpacing: 0.0,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
