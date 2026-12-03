import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';

/// An event's cover image. An event without one (organisers may leave
/// `eventCoverImage` empty) or an image that fails to load shows a themed
/// placeholder instead of crashing the list (2026-12-03, JK R2 had none).
///
/// No [height]: the whole image is shown at its own proportions across
/// [width] (nothing cut off); the placeholder is then 16:9.
class EventCoverImage extends StatelessWidget {
  const EventCoverImage({
    super.key,
    required this.url,
    this.height,
    this.width = double.infinity,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final double? height;
  final double width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final link = (url ?? '').trim();
    if (link.isEmpty) {
      return _placeholder(context);
    }
    return Image.network(
      getCORSProxyUrl(link),
      width: width,
      height: height,
      fit: height == null ? BoxFit.fitWidth : fit,
      errorBuilder: (context, _, __) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final box = Container(
      width: width,
      height: height,
      color: theme.alternate,
      alignment: Alignment.center,
      child: Icon(Icons.flag_rounded, color: theme.primary, size: 48.0),
    );
    return height == null ? AspectRatio(aspectRatio: 16 / 9, child: box) : box;
  }
}
