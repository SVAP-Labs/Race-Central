import '/backend/supabase/supabase.dart';
import '/components/app_empty_state.dart';
import '/components/app_page.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/pages/user_pages/function_pages/event_info_helpers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'trackdetails_model.dart';
export 'trackdetails_model.dart';

/// Track Info: track name and location, the track image and the track facts
/// (total length, start pole, corners). Built on the shared [AppPage] template.
class TrackdetailsWidget extends StatefulWidget {
  const TrackdetailsWidget({
    super.key,
    required this.trackID,
  });

  final String? trackID;

  static String routeName = 'trackdetails';
  static String routePath = '/trackdetails';

  @override
  State<TrackdetailsWidget> createState() => _TrackdetailsWidgetState();
}

class _TrackdetailsWidgetState extends State<TrackdetailsWidget> {
  late TrackdetailsModel _model;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => TrackdetailsModel());
    if (hasEventInfoId(widget.trackID)) {
      _trackFuture = _loadTrack();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  /// Track row, loaded once (E7); replaced by Retry.
  Future<List<RaceTracksRow>>? _trackFuture;

  Future<List<RaceTracksRow>> _loadTrack() => RaceTracksTable().queryRows(
        queryFn: (q) => q.eq(
          'id',
          widget.trackID!,
        ),
        limit: 1,
      );

  static const String _title = 'Track Info';

  Widget _missing() => const AppPage.message(
        title: _title,
        message: AppEmptyState(
          icon: Icons.map_rounded,
          title: kTrackMissingTitle,
          message: kTrackMissingMessage,
        ),
      );

  @override
  Widget build(BuildContext context) {
    // E1: no id -> no query (a null id would drop the filter).
    if (_trackFuture == null) {
      return _missing();
    }
    return FutureBuilder<List<RaceTracksRow>>(
      future: _trackFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AppPage.message(
            title: _title,
            message: EventInfoErrorState(
              onRetry: () => safeSetState(() => _trackFuture = _loadTrack()),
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
        final track = rows.isNotEmpty ? rows.first : null;
        if (track == null) {
          return _missing();
        }
        return _TrackBody(track: track);
      },
    );
  }
}

class _TrackBody extends StatelessWidget {
  const _TrackBody({required this.track});

  final RaceTracksRow track;

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final image = (track.trackImage ?? '').trim();
    return AppPage(
      title: 'Track Info',
      children: [
        AppInfoCard(
          icon: Icons.track_changes,
          title: valueOrDash(track.trackName),
          detail: valueOrDash(track.trackLocation),
          detailIcon: Icons.location_on_rounded,
        ),
        // Photo in its own card below the name, never behind the header
        // (user 2026-12-22). No photo or a broken link = placeholder card.
        AppCard(
          padding: const EdgeInsets.all(8.0),
          child: image.isEmpty
              ? const _NoTrackImage()
              : ClipRRect(
                  borderRadius: BorderRadius.circular(16.0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 160.0,
                      maxHeight: 360.0,
                    ),
                    child: Image.network(
                      getCORSProxyUrl(image),
                      width: double.infinity,
                      fit: BoxFit.contain,
                      semanticLabel: 'Track image',
                      errorBuilder: (_, __, ___) => const _NoTrackImage(),
                    ),
                  ),
                ),
        ),
        const AppSectionHeading('Track Details'),
        AppStatGrid(
          tiles: [
            AppStatTile(
              icon: Icons.straighten_rounded,
              label: 'Total Length',
              value: valueOrDash(track.trackLength),
            ),
            AppStatTile(
              icon: Icons.sort_outlined,
              label: 'Start Pole',
              value: valueOrDash(track.poleDirection),
            ),
            AppStatTile(
              icon: Icons.rounded_corner,
              label: 'Corners',
              value: track.trackCorners?.toString() ?? kMissingValue,
              tone: theme.tertiary,
            ),
          ],
        ),
      ],
    );
  }
}

/// Shown in the image card when the track has no photo (or it fails to load).
class _NoTrackImage extends StatelessWidget {
  const _NoTrackImage();

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Semantics(
      label: 'No track image',
      child: ExcludeSemantics(
        child: Container(
          height: 160.0,
          decoration: BoxDecoration(
            color: theme.secondary,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.image_not_supported_outlined,
                color: theme.tertiary,
                size: 32.0,
              ),
              const SizedBox(height: 8.0),
              Text(
                'No track image',
                style: theme.bodyMedium.override(
                  font: GoogleFonts.inter(fontWeight: FontWeight.w500),
                  color: theme.secondaryText,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
