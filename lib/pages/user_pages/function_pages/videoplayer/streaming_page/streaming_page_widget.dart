import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_page.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/flutter_flow_youtube_player.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'streaming_page_model.dart';
export 'streaming_page_model.dart';

/// Live Streaming: the event's YouTube stream in a rounded player card and a
/// button to the YouTube channel. Built on the shared [AppPage] template.
class StreamingPageWidget extends StatefulWidget {
  const StreamingPageWidget({
    super.key,
    required this.eventID,
  });

  final String? eventID;

  static String routeName = 'streamingPage';
  static String routePath = '/streamingPage';

  @override
  State<StreamingPageWidget> createState() => _StreamingPageWidgetState();
}

class _StreamingPageWidgetState extends State<StreamingPageWidget> {
  late StreamingPageModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => StreamingPageModel());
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

  /// Event row, loaded once (E7); replaced by Retry.
  Future<List<EventsRow>>? _eventFuture;

  Future<List<EventsRow>> _loadEvent() => EventsTable().queryRows(
        queryFn: (q) => q.eq(
          'event_uid',
          widget.eventID!,
        ),
        limit: 1,
      );

  static const String _title = 'Live Streaming';

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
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
            message: EventInfoErrorState(
              onRetry: () => safeSetState(() => _eventFuture = _loadEvent()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const AppPage.loading(
            title: _title,
            skeleton: EventInfoLoading(),
          );
        }
        final rows = snapshot.data!;
        final event = rows.isNotEmpty ? rows.first : null;
        final rawStreamingLink = event?.streamingLink?.trim();
        final streamingLink = isUsableLink(rawStreamingLink) &&
                youtubeVideoIdFromUrl(rawStreamingLink!) != null
            ? rawStreamingLink
            : null;
        final theme = FlutterFlowTheme.of(context);

        return YoutubeFullScreenWrapper(
          child: AppPage(
            title: _title,
            // No fade over the YouTube player (platform view): it can hide
            // the video preview (user 2026-12-23).
            animateEntrance: false,
            children: [
              // E9: no (or unreadable) stream link -> message instead of an
              // empty black box.
              if (streamingLink == null)
                const AppEmptyState(
                  icon: Icons.live_tv_rounded,
                  title: kStreamMissingTitle,
                  message: kStreamMissingMessage,
                )
              else
                // The player keeps its 16:9 ratio at the card's width.
                LayoutBuilder(
                  builder: (context, constraints) => DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(22.0),
                      boxShadow: const [
                        BoxShadow(
                          blurRadius: 16.0,
                          color: Color(0x33000000),
                          offset: Offset(0.0, 6.0),
                        ),
                      ],
                    ),
                    // No ClipRRect: clipping a platform view can stop the
                    // video preview from drawing (as before the restyle).
                    child: FlutterFlowYoutubePlayer(
                      url: streamingLink,
                      width: constraints.maxWidth,
                      autoPlay: false,
                      looping: true,
                      mute: true,
                      showControls: true,
                      showFullScreen: true,
                      strictRelatedVideos: true,
                    ),
                  ),
                ),
              FFButtonWidget(
                onPressed: () async {
                  // E9: no channel / 'NA' -> message; a failed launch ->
                  // styled error (was an uncaught throw).
                  await launchEventInfoLink(
                    context,
                    event?.eventYTChannel,
                    missingMessage: kChannelMissingMessage,
                  );
                },
                text: 'Watch on YouTube Channel',
                icon: const Icon(Icons.smart_display, size: 22.0),
                options: FFButtonOptions(
                  width: double.infinity,
                  height: 52.0,
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(8.0, 0.0, 16.0, 0.0),
                  iconPadding: EdgeInsets.zero,
                  color: theme.error,
                  textStyle: theme.titleSmall.override(
                    font: GoogleFonts.interTight(fontWeight: FontWeight.w600),
                    color: Colors.white,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w600,
                  ),
                  elevation: 0.0,
                  borderSide: const BorderSide(color: Colors.transparent),
                  borderRadius: BorderRadius.circular(16.0),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
